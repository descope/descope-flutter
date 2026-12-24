import Foundation
#if os(iOS)
import PassKit
#endif

enum WalletFailure {
    static let noPresentation = "WalletNoPresentation"
    static let unsupported = "WalletUnsupported"
    static let failed = "WalletFailed"
}

enum WalletResult: Equatable {
    case presentation(protocol: String, response: String)
    case failure(failure: String, reason: String, message: String?)
}

struct WalletError: Error, Equatable {
    var failure: String
    var reason: String
    var message: String?

    var result: WalletResult {
        return .failure(failure: failure, reason: reason, message: message)
    }

    static func unsupported(_ reason: String) -> WalletError {
        return WalletError(failure: WalletFailure.unsupported, reason: reason)
    }

    static func failed(_ reason: String) -> WalletError {
        return WalletError(failure: WalletFailure.failed, reason: reason)
    }
}

struct WalletClaim: Equatable {
    var namespace: String
    var element: String
    var intentToRetain: Bool
}

struct AppleNativeRequest: Equatable {
    var nonce: Data
    var merchantIdentifier: String
    var claims: [WalletClaim]
}

enum WalletRequest {
    static let appleNativeProtocol = "apple-native"
    static let mdlDocType = "org.iso.18013.5.1.mDL"
    static let mdlNamespace = "org.iso.18013.5.1"
    static let aamvaNamespace = "org.iso.18013.5.1.aamva"

    static var isSupported: Bool {
        #if os(iOS)
        if #available(iOS 16.0, *) {
            return true
        }
        #endif
        return false
    }

    static func parseRequest(_ requests: [[String: Any]]) throws(WalletError) -> AppleNativeRequest {
        guard let data = requests.first(where: { $0["protocol"] as? String == appleNativeProtocol })?["data"] as? [String: Any] else { throw .failed("no_apple_native_request") }
        guard data["docType"] as? String == mdlDocType else { throw .failed("unsupported_doc_type") }
        guard let merchantIdentifier = data["merchantIdentifier"] as? String, !merchantIdentifier.isEmpty else { throw .failed("missing_merchant_identifier") }
        guard let nonceString = data["nonce"] as? String, let nonce = Data(base64URLEncoded: nonceString), !nonce.isEmpty else { throw .failed("invalid_nonce") }

        var claims: [WalletClaim] = []
        for raw in data["claims"] as? [[String: Any]] ?? [] {
            let path = raw["path"] as? [String] ?? []
            guard path.count == 2 else { throw .failed("unsupported_element:\(path.joined(separator: "/"))") }
            claims.append(WalletClaim(namespace: path[0], element: path[1], intentToRetain: raw["intentToRetain"] as? Bool ?? false))
        }
        return AppleNativeRequest(nonce: nonce, merchantIdentifier: merchantIdentifier, claims: claims)
    }
}

#if os(iOS)

@MainActor
final class WalletPresenter {
    private var controller: AnyObject?

    func present(requests: [[String: Any]]) async -> WalletResult {
        guard #available(iOS 16.0, *) else { return WalletError.unsupported("ios_version").result }
        guard controller == nil else { return WalletError.failed("request_in_progress").result }

        let request: AppleNativeRequest
        do {
            request = try WalletRequest.parseRequest(requests)
        } catch {
            return error.result
        }

        let descriptor = PKIdentityDriversLicenseDescriptor()
        for claim in request.claims {
            guard let element = claim.identityElement() else { continue }
            descriptor.addElements([element], intentToStore: claim.intentToRetain ? .mayStore : .willNotStore)
        }
        guard !descriptor.elements.isEmpty else { return WalletError.unsupported("no_supported_elements").result }

        let identityRequest = PKIdentityRequest()
        identityRequest.descriptor = descriptor
        identityRequest.nonce = request.nonce
        identityRequest.merchantIdentifier = request.merchantIdentifier

        let controller = PKIdentityAuthorizationController()
        self.controller = controller
        defer { self.controller = nil }

        do {
            let encryptedData: Data = try await withCheckedThrowingContinuation { continuation in
                controller.requestDocument(identityRequest) { document, error in
                    if let document {
                        continuation.resume(returning: document.encryptedData)
                    } else {
                        continuation.resume(throwing: error ?? PKIdentityError(.unknown))
                    }
                }
            }
            return .presentation(protocol: WalletRequest.appleNativeProtocol, response: encryptedData.base64EncodedString())
        } catch let error as PKIdentityError {
            return error.code.walletResult(message: error.localizedDescription)
        } catch {
            return .failure(failure: WalletFailure.failed, reason: String(describing: type(of: error)), message: error.localizedDescription)
        }
    }

    func cancel() {
        guard #available(iOS 16.0, *), let controller = controller as? PKIdentityAuthorizationController else { return }
        controller.cancelRequest()
    }
}

@available(iOS 16.0, *)
extension PKIdentityError.Code {
    func walletResult(message: String?) -> WalletResult {
        switch self {
        case .cancelled: return .failure(failure: WalletFailure.noPresentation, reason: "cancelled", message: message)
        case .notSupported, .regionNotSupported: return .failure(failure: WalletFailure.unsupported, reason: name, message: message)
        default: return .failure(failure: WalletFailure.failed, reason: name, message: message)
        }
    }

    var name: String {
        switch self {
        case .unknown: return "unknown"
        case .notSupported: return "notSupported"
        case .cancelled: return "cancelled"
        case .networkUnavailable: return "networkUnavailable"
        case .noElementsRequested: return "noElementsRequested"
        case .requestAlreadyInProgress: return "requestAlreadyInProgress"
        case .invalidNonce: return "invalidNonce"
        case .invalidElement: return "invalidElement"
        case .regionNotSupported: return "regionNotSupported"
        @unknown default: return "code\(rawValue)"
        }
    }
}

@available(iOS 16.0, *)
extension WalletClaim {
    func identityElement() -> PKIdentityElement? {
        switch namespace {
        case WalletRequest.mdlNamespace: return mdlElement()
        case WalletRequest.aamvaNamespace: return aamvaElement()
        default: return nil
        }
    }

    private func mdlElement() -> PKIdentityElement? {
        if element.hasPrefix("age_over_"), let age = Int(element.dropFirst("age_over_".count)) {
            return .age(atLeast: age)
        }
        switch element {
        case "given_name": return .givenName
        case "family_name": return .familyName
        case "portrait": return .portrait
        case "resident_address": return .address
        case "issuing_authority": return .issuingAuthority
        case "issue_date": return .documentIssueDate
        case "expiry_date": return .documentExpirationDate
        case "document_number": return .documentNumber
        case "driving_privileges": return .drivingPrivileges
        case "age_in_years": return .age
        case "birth_date": return .dateOfBirth
        default: break
        }
        if #available(iOS 17.2, *), element == "sex" {
            return .sex
        }
        #if compiler(>=6.2) // Xcode 26.0
        if #available(iOS 26.0, *) {
            switch element {
            case "height": return .height
            case "weight": return .weight
            case "eye_colour": return .eyeColor
            case "hair_colour": return .hairColor
            default: break
            }
        }
        #endif
        #if compiler(>=6.3) // Xcode 26.4
        if #available(iOS 26.4, *) {
            switch element {
            case "signature_usual_mark": return .signatureUsualMark
            case "birth_place": return .placeOfBirth
            case "nationality": return .nationality
            default: break
            }
        }
        #endif
        return nil
    }

    private func aamvaElement() -> PKIdentityElement? {
        if #available(iOS 17.2, *), element == "DHS_compliance" {
            return .documentDHSComplianceStatus
        }
        #if compiler(>=6.2) // Xcode 26.0
        if #available(iOS 26.0, *) {
            switch element {
            case "organ_donor": return .organDonorStatus
            case "veteran": return .veteranStatus
            default: break
            }
        }
        #endif
        #if compiler(>=6.3) // Xcode 26.4
        if #available(iOS 26.4, *), element == "DHS_temporary_lawful_status" {
            return .dhsTemporaryLawfulStatus
        }
        #endif
        return nil
    }
}

#endif
