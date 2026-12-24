import Foundation

final class Wallet: DescopeWallet, Route {
    let client: DescopeClient

    init(client: DescopeClient) {
        self.client = client
    }

    var isSupported: Bool {
        return WalletRequest.isSupported
    }

    @MainActor
    func signIn(loginId: String, options: [SignInOptions]) async throws(DescopeError) -> AuthenticationResponse {
        guard isSupported else { throw DescopeError.walletUnsupported }

        logger.info("Starting wallet sign in", loginId)
        let (refreshJwt, loginOptions) = try options.convert()
        let startResponse = try await client.walletSignInStart(loginId: loginId, refreshJwt: refreshJwt, options: loginOptions)

        logger.info("Requesting an ID from Apple Wallet for wallet sign in", startResponse.transactionId)
        let (walletProtocol, response) = try await present(requests: startResponse.requests)

        logger.info("Finishing wallet sign in", startResponse.transactionId)
        let jwtResponse = try await client.walletSignInFinish(transactionId: startResponse.transactionId, protocol: walletProtocol, response: response)

        guard !Task.isCancelled else { throw DescopeError.walletCancelled }
        return try jwtResponse.convert()
    }

    @MainActor
    func enroll(refreshJwt: String, claims: [DescopeWalletClaim]) async throws(DescopeError) -> DescopeWalletDocument {
        guard isSupported else { throw DescopeError.walletUnsupported }

        logger.info("Starting wallet enrollment")
        let startResponse = try await client.walletEnrollStart(refreshJwt: refreshJwt, claims: claims)

        logger.info("Requesting an ID from Apple Wallet for wallet enrollment", startResponse.transactionId)
        let (walletProtocol, response) = try await present(requests: startResponse.requests)

        logger.info("Finishing wallet enrollment", startResponse.transactionId)
        let finishResponse = try await client.walletEnrollFinish(transactionId: startResponse.transactionId, protocol: walletProtocol, response: response)
        return finishResponse.convert()
    }

    @MainActor
    func verify(claims: [DescopeWalletClaim]) async throws(DescopeError) -> DescopeWalletDocument {
        guard isSupported else { throw DescopeError.walletUnsupported }

        logger.info("Starting wallet verification")
        let startResponse = try await client.walletVerifyStart(claims: claims)

        logger.info("Requesting an ID from Apple Wallet for wallet verification", startResponse.transactionId)
        let (walletProtocol, response) = try await present(requests: startResponse.requests)

        logger.info("Finishing wallet verification", startResponse.transactionId)
        let finishResponse = try await client.walletVerifyFinish(transactionId: startResponse.transactionId, protocol: walletProtocol, response: response)

        guard !Task.isCancelled else { throw DescopeError.walletCancelled }
        return finishResponse.convert()
    }

    @MainActor
    private func present(requests: [[String: Any]]) async throws(DescopeError) -> (protocol: String, response: String) {
        #if os(iOS)
        guard !Task.isCancelled else { throw DescopeError.walletCancelled }
        let presenter = WalletPresenter()
        let result = await withTaskCancellationHandler {
            await presenter.present(requests: requests)
        } onCancel: {
            Task { @MainActor in presenter.cancel() }
        }
        switch result {
        case let .presentation(protocol: walletProtocol, response: response):
            return (walletProtocol, response)
        case let .failure(failure: failure, reason: reason, message: message):
            if failure == WalletFailure.noPresentation {
                logger.info("Wallet request cancelled", reason)
            } else {
                logger.error("Wallet request failed", failure, reason, message)
            }
            throw DescopeError(walletFailure: failure, reason: reason, message: message)
        }
        #else
        throw DescopeError.walletUnsupported
        #endif
    }
}

extension DescopeError {
    init(walletFailure failure: String, reason: String, message: String?) {
        let error: DescopeError
        switch failure {
        case WalletFailure.noPresentation: error = .walletCancelled
        case WalletFailure.unsupported: error = .walletUnsupported
        default: error = .walletFailed
        }
        self = error.with(message: message ?? reason)
    }
}

extension DescopeClient.WalletFinishResponse {
    func convert() -> DescopeWalletDocument {
        return DescopeWalletDocument(walletId: walletId, docType: docType ?? "", jurisdiction: jurisdiction ?? "", claims: claims, missing: missing)
    }
}
