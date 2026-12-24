
import Foundation

final class DescopeClient: HTTPClient, @unchecked Sendable {
    let config: DescopeConfig
    
    init(config: DescopeConfig) {
        self.config = config
        let baseURL = config.baseURL ?? baseURLForProjectId(config.projectId)
        super.init(baseURL: baseURL, logger: config.logger, networkClient: config.networkClient)
    }
    
    // MARK: - OTP
    
    func otpSignUp(with method: DeliveryMethod, loginId: String, details: SignUpDetails?) async throws(DescopeError) -> MaskedAddress {
        return try await post("auth/otp/signup/\(method.rawValue)", body: [
            "loginId": loginId,
            "user": details?.dictValue,
        ])
    }
    
    func otpSignIn(with method: DeliveryMethod, loginId: String, refreshJwt: String?, options: LoginOptions?) async throws(DescopeError) -> MaskedAddress {
        return try await post("auth/otp/signin/\(method.rawValue)", headers: authorization(with: refreshJwt), body: [
            "loginId": loginId,
            "loginOptions": options?.dictValue,
        ])
    }
    
    func otpSignUpIn(with method: DeliveryMethod, loginId: String, refreshJwt: String?, options: LoginOptions?) async throws(DescopeError) -> MaskedAddress {
        return try await post("auth/otp/signup-in/\(method.rawValue)", headers: authorization(with: refreshJwt), body: [
            "loginId": loginId,
            "loginOptions": options?.dictValue,
        ])
    }
    
    func otpVerify(with method: DeliveryMethod, loginId: String, code: String) async throws(DescopeError) -> JWTResponse {
        return try await post("auth/otp/verify/\(method.rawValue)", body: [
            "loginId": loginId,
            "code": code,
        ])
    }
    
    func otpUpdateEmail(_ email: String, loginId: String, refreshJwt: String, options: UpdateOptions) async throws(DescopeError) -> MaskedAddress {
        return try await post("auth/otp/update/email", headers: authorization(with: refreshJwt), body: [
            "loginId": loginId,
            "email": email,
            "addToLoginIDs": options.contains(.addToLoginIds),
            "onMergeUseExisting": options.contains(.onMergeUseExisting),
        ])
    }
    
    func otpUpdatePhone(_ phone: String, with method: DeliveryMethod, loginId: String, refreshJwt: String, options: UpdateOptions) async throws(DescopeError) -> MaskedAddress {
        try method.ensurePhoneMethod()
        return try await post("auth/otp/update/phone/\(method.rawValue)", headers: authorization(with: refreshJwt), body: [
            "loginId": loginId,
            "phone": phone,
            "addToLoginIDs": options.contains(.addToLoginIds),
            "onMergeUseExisting": options.contains(.onMergeUseExisting),
        ])
    }
    
    // MARK: - TOTP
    
    struct TOTPResponse: JSONResponse {
        var provisioningURL: String
        var image: String
        var key: String
    }
    
    func totpSignUp(loginId: String, details: SignUpDetails?) async throws(DescopeError) -> TOTPResponse {
        return try await post("auth/totp/signup", body: [
            "loginId": loginId,
            "user": details?.dictValue,
        ])
    }
    
    func totpVerify(loginId: String, code: String, refreshJwt: String?, options: LoginOptions?) async throws(DescopeError) -> JWTResponse {
        return try await post("auth/totp/verify", headers: authorization(with: refreshJwt), body: [
            "loginId": loginId,
            "code": code,
            "loginOptions": options?.dictValue,
        ])
    }
    
    func totpUpdate(loginId: String, refreshJwt: String) async throws(DescopeError) -> TOTPResponse {
        return try await post("auth/totp/update", headers: authorization(with: refreshJwt), body: [
            "loginId": loginId,
        ])
    }
    
    // MARK: - Passkey
    
    struct PasskeyStartResponse: JSONResponse {
        var transactionId: String
        var options: String
        var create: Bool
    }
    
    func passkeySignUpStart(loginId: String, details: SignUpDetails?) async throws(DescopeError) -> PasskeyStartResponse {
        return try await post("auth/webauthn/signup/start", body: [
            "loginId": loginId,
            "user": details?.dictValue,
        ])
    }
    
    func passkeySignUpFinish(transactionId: String, response: String) async throws(DescopeError) -> JWTResponse {
        return try await post("auth/webauthn/signup/finish", body: [
            "transactionId": transactionId,
            "response": response,
        ])
    }
    
    func passkeySignInStart(loginId: String, refreshJwt: String?, options: LoginOptions?) async throws(DescopeError) -> PasskeyStartResponse {
        return try await post("auth/webauthn/signin/start", headers: authorization(with: refreshJwt), body: [
            "loginId": loginId,
            "loginOptions": options?.dictValue,
        ])
    }
    
    func passkeySignInFinish(transactionId: String, response: String) async throws(DescopeError) -> JWTResponse {
        return try await post("auth/webauthn/signin/finish", body: [
            "transactionId": transactionId,
            "response": response,
        ])
    }
    
    func passkeySignUpInStart(loginId: String, refreshJwt: String?, options: LoginOptions?) async throws(DescopeError) -> PasskeyStartResponse {
        return try await post("auth/webauthn/signup-in/start", headers: authorization(with: refreshJwt), body: [
            "loginId": loginId,
            "loginOptions": options?.dictValue,
        ])
    }
    
    func passkeyAddStart(loginId: String, refreshJwt: String) async throws(DescopeError) -> PasskeyStartResponse {
        return try await post("auth/webauthn/update/start", headers: authorization(with: refreshJwt), body: [
            "loginId": loginId,
        ])
    }
    
    func passkeyAddFinish(transactionId: String, response: String) async throws(DescopeError) {
        try await post("auth/webauthn/update/finish", body: [
            "transactionId": transactionId,
            "response": response,
        ])
    }
    
    // MARK: - Wallet

    struct WalletStartResponse: JSONResponse, @unchecked Sendable {
        var transactionId: String
        var requests: [[String: Any]] = []

        enum CodingKeys: String, CodingKey {
            case transactionId
        }

        mutating func setValues(from data: Data, response: HTTPURLResponse) throws {
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
            requests = json["requests"] as? [[String: Any]] ?? []
        }
    }

    struct WalletFinishResponse: JSONResponse, @unchecked Sendable {
        var walletId: String?
        var docType: String?
        var jurisdiction: String?
        var claims: [String: Any] = [:]
        var missing: [[String]] = []

        enum CodingKeys: String, CodingKey {
            case walletId, docType, jurisdiction
        }

        mutating func setValues(from data: Data, response: HTTPURLResponse) throws {
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
            claims = json["claims"] as? [String: Any] ?? [:]
            missing = (json["missing"] as? [[String: Any]] ?? []).compactMap { $0["path"] as? [String] }
        }
    }

    func walletSignInStart(loginId: String, refreshJwt: String?, options: LoginOptions?) async throws(DescopeError) -> WalletStartResponse {
        return try await post("auth/wallet/signin/start", headers: authorization(with: refreshJwt), body: [
            "loginId": loginId,
            "loginOptions": options?.dictValue,
        ])
    }

    func walletSignInFinish(transactionId: String, protocol: String, response: String) async throws(DescopeError) -> JWTResponse {
        return try await post("auth/wallet/signin/finish", body: [
            "transactionId": transactionId,
            "protocol": `protocol`,
            "response": response,
        ])
    }

    func walletEnrollStart(refreshJwt: String, claims: [DescopeWalletClaim]) async throws(DescopeError) -> WalletStartResponse {
        return try await post("auth/wallet/update/start", headers: authorization(with: refreshJwt), body: [
            "claims": claims.map { ["path": $0.path, "intentToRetain": $0.intentToRetain] },
        ])
    }

    func walletEnrollFinish(transactionId: String, protocol: String, response: String) async throws(DescopeError) -> WalletFinishResponse {
        return try await post("auth/wallet/update/finish", body: [
            "transactionId": transactionId,
            "protocol": `protocol`,
            "response": response,
        ])
    }

    func walletVerifyStart(claims: [DescopeWalletClaim]) async throws(DescopeError) -> WalletStartResponse {
        return try await post("auth/wallet/verify/start", body: [
            "claims": claims.map { ["path": $0.path, "intentToRetain": $0.intentToRetain] },
        ])
    }

    func walletVerifyFinish(transactionId: String, protocol: String, response: String) async throws(DescopeError) -> WalletFinishResponse {
        return try await post("auth/wallet/verify/finish", body: [
            "transactionId": transactionId,
            "protocol": `protocol`,
            "response": response,
        ])
    }

    // MARK: - Password
    
    func passwordSignUp(loginId: String, password: String, details: SignUpDetails?) async throws(DescopeError) -> JWTResponse {
        return try await post("auth/password/signup", body: [
            "loginId": loginId,
            "user": details?.dictValue,
            "password": password,
        ])
    }
    
    func passwordSignIn(loginId: String, password: String) async throws(DescopeError) -> JWTResponse {
        return try await post("auth/password/signin", body: [
            "loginId": loginId,
            "password": password,
        ])
    }
    
    func passwordUpdate(loginId: String, newPassword: String, refreshJwt: String) async throws(DescopeError) {
        try await post("auth/password/update", headers: authorization(with: refreshJwt), body: [
            "loginId": loginId,
            "newPassword": newPassword,
        ])
    }
    
    func passwordReplace(loginId: String, oldPassword: String, newPassword: String) async throws(DescopeError) -> JWTResponse {
        return try await post("auth/password/replace", body: [
            "loginId": loginId,
            "oldPassword": oldPassword,
            "newPassword": newPassword,
        ])
    }
    
    func passwordSendReset(loginId: String, redirectURL: String?) async throws(DescopeError) {
        try await post("auth/password/reset", body: [
            "loginId": loginId,
            "redirectUrl": redirectURL,
        ])
    }
    
    struct PasswordPolicyResponse: JSONResponse {
        var minLength: Int
        var lowercase: Bool
        var uppercase: Bool
        var number: Bool
        var nonAlphanumeric: Bool
    }
    
    func passwordGetPolicy() async throws(DescopeError) -> PasswordPolicyResponse {
        return try await get("auth/password/policy")
    }

    
    // MARK: - Magic Link
    
    func magicLinkSignUp(with method: DeliveryMethod, loginId: String, details: SignUpDetails?, redirectURL: String?) async throws(DescopeError) -> MaskedAddress {
        return try await post("auth/magiclink/signup/\(method.rawValue)", body: [
            "loginId": loginId,
            "user": details?.dictValue,
            "redirectUrl": redirectURL,
        ])
    }
    
    func magicLinkSignIn(with method: DeliveryMethod, loginId: String, redirectURL: String?, refreshJwt: String?, options: LoginOptions?) async throws(DescopeError) -> MaskedAddress {
        return try await post("auth/magiclink/signin/\(method.rawValue)", headers: authorization(with: refreshJwt), body: [
            "loginId": loginId,
            "redirectUrl": redirectURL,
            "loginOptions": options?.dictValue,
        ])
    }
    
    func magicLinkSignUpOrIn(with method: DeliveryMethod, loginId: String, redirectURL: String?, refreshJwt: String?, options: LoginOptions?) async throws(DescopeError) -> MaskedAddress {
        return try await post("auth/magiclink/signup-in/\(method.rawValue)", headers: authorization(with: refreshJwt), body: [
            "loginId": loginId,
            "redirectUrl": redirectURL,
            "loginOptions": options?.dictValue,
        ])
    }
    
    func magicLinkVerify(token: String) async throws(DescopeError) -> JWTResponse {
        return try await post("auth/magiclink/verify", body: [
            "token": token,
        ])
    }
    
    func magicLinkUpdateEmail(_ email: String, loginId: String, redirectURL: String?, refreshJwt: String, options: UpdateOptions) async throws(DescopeError) -> MaskedAddress {
        return try await post("auth/magiclink/update/email", headers: authorization(with: refreshJwt), body: [
            "loginId": loginId,
            "email": email,
            "redirectUrl": redirectURL,
            "addToLoginIDs": options.contains(.addToLoginIds),
            "onMergeUseExisting": options.contains(.onMergeUseExisting),
        ])
    }
    
    func magicLinkUpdatePhone(_ phone: String, with method: DeliveryMethod, loginId: String, redirectURL: String?, refreshJwt: String, options: UpdateOptions) async throws(DescopeError) -> MaskedAddress {
        try method.ensurePhoneMethod()
        return try await post("auth/magiclink/update/phone/\(method.rawValue)", headers: authorization(with: refreshJwt), body: [
            "loginId": loginId,
            "phone": phone,
            "redirectUrl": redirectURL,
            "addToLoginIDs": options.contains(.addToLoginIds),
            "onMergeUseExisting": options.contains(.onMergeUseExisting),
        ])
    }
    
    // MARK: - Enchanted Link
    
    struct EnchantedLinkResponse: JSONResponse {
        var linkId: String
        var pendingRef: String
        var maskedEmail: String
    }
    
    func enchantedLinkSignUp(loginId: String, details: SignUpDetails?, redirectURL: String?) async throws(DescopeError) -> EnchantedLinkResponse {
        return try await post("auth/enchantedlink/signup/email", body: [
            "loginId": loginId,
            "user": details?.dictValue,
            "redirectUrl": redirectURL,
        ])
    }
    
    func enchantedLinkSignIn(loginId: String, redirectURL: String?, refreshJwt: String?, options: LoginOptions?) async throws(DescopeError) -> EnchantedLinkResponse {
        try await post("auth/enchantedlink/signin/email", headers: authorization(with: refreshJwt), body: [
            "loginId": loginId,
            "redirectUrl": redirectURL,
            "loginOptions": options?.dictValue,
        ])
    }
    
    func enchantedLinkSignUpOrIn(loginId: String, redirectURL: String?, refreshJwt: String?, options: LoginOptions?) async throws(DescopeError) -> EnchantedLinkResponse {
        try await post("auth/enchantedlink/signup-in/email", headers: authorization(with: refreshJwt), body: [
            "loginId": loginId,
            "redirectUrl": redirectURL,
            "loginOptions": options?.dictValue,
        ])
    }
    
    func enchantedLinkUpdateEmail(_ email: String, loginId: String, redirectURL: String?, refreshJwt: String, options: UpdateOptions) async throws(DescopeError) -> EnchantedLinkResponse {
        return try await post("auth/enchantedlink/update/email", headers: authorization(with: refreshJwt), body: [
            "loginId": loginId,
            "email": email,
            "redirectUrl": redirectURL,
            "addToLoginIDs": options.contains(.addToLoginIds),
            "onMergeUseExisting": options.contains(.onMergeUseExisting),
        ])
    }
    
    func enchantedLinkPendingSession(pendingRef: String) async throws(DescopeError) -> JWTResponse {
        return try await post("auth/enchantedlink/pending-session", body: [
            "pendingRef": pendingRef,
        ])
    }
    
    // MARK: - Push
    
    func pushEnrollDevice(provider: String, token: String, device: String, refreshJwt: String) async throws(DescopeError) {
        try await post("auth/push/update", headers: authorization(with: refreshJwt), body: [
            "provider": provider,
            "token": token,
            "device": device,
        ])
    }
    
    func pushSignInFinish(transactionId: String, approved: Bool, refreshJwt: String) async throws(DescopeError) {
        try await post("auth/push/signin/finish", headers: authorization(with: refreshJwt), body: [
            "transactionId": transactionId,
            "result": approved ? "approved" : "denied",
        ])
    }
    
    // MARK: - OAuth
    
    struct OAuthResponse: JSONResponse {
        var url: String
    }
    
    struct OAuthNativeStartResponse: JSONResponse {
        var clientId: String
        var stateId: String
        var nonce: String
        var implicit: Bool
    }
    
    func oauthWebStart(provider: OAuthProvider, redirectURL: String?, refreshJwt: String?, options: LoginOptions?) async throws(DescopeError) -> OAuthResponse {
        return try await post("auth/oauth/authorize", headers: authorization(with: refreshJwt), params: [
            "provider": provider.name,
            "redirectUrl": redirectURL
        ], body: options?.dictValue ?? [:])
    }
    
    func oauthWebExchange(code: String) async throws(DescopeError) -> JWTResponse {
        return try await post("auth/oauth/exchange", body: [
            "code": code
        ])
    }

    func oauthNativeStart(provider: OAuthProvider, refreshJwt: String?, options: LoginOptions?) async throws(DescopeError) -> OAuthNativeStartResponse {
        return try await post("auth/oauth/native/start", headers: authorization(with: refreshJwt), body: [
            "provider": provider.name,
            "loginOptions": options?.dictValue
        ])
    }
    
    func oauthNativeFinish(provider: OAuthProvider, stateId: String, user: String?, authorizationCode: String?, identityToken: String?) async throws(DescopeError) -> JWTResponse {
        return try await post("auth/oauth/native/finish", body: [
            "provider": provider.name,
            "stateId": stateId,
            "user": user,
            "code": authorizationCode,
            "idToken": identityToken,
        ])
    }
    
    // MARK: - SSO
    
    struct SSOResponse: JSONResponse {
        var url: String
    }
    
    func ssoStart(emailOrTenantName: String, redirectURL: String?, refreshJwt: String?, options: LoginOptions?) async throws(DescopeError) -> OAuthResponse {
        return try await post("auth/saml/authorize", headers: authorization(with: refreshJwt), params: [
            "tenant": emailOrTenantName,
            "redirectUrl": redirectURL
        ], body: options?.dictValue ?? [:])
    }
    
    func ssoExchange(code: String) async throws(DescopeError) -> JWTResponse {
        return try await post("auth/saml/exchange", body: [
            "code": code
        ])
    }
    
    // MARK: - Access Key
    
    struct AccessKeyExchangeResponse: JSONResponse {
        var sessionJwt: String
    }
    
    func accessKeyExchange(_ accessKey: String) async throws(DescopeError) -> AccessKeyExchangeResponse {
        return try await post("auth/accesskey/exchange", headers: authorization(with: accessKey))
    }
    
    // MARK: - Flow
    
    func flowExchange(authorizationCode: String, codeVerifier: String) async throws(DescopeError) -> JWTResponse {
        return try await post("flow/exchange", body: [
            "authorizationCode": authorizationCode,
            "codeVerifier": codeVerifier,
        ])
    }
    
    func flowPrime(codeChallenge: String, flowId: String, refreshJwt: String) async throws(DescopeError) {
        try await post("flow/prime", headers: authorization(with: refreshJwt), body: [
            "codeChallenge": codeChallenge,
            "flowId": flowId,
        ])
    }
    
    // MARK: - Others
    
    func me(refreshJwt: String) async throws(DescopeError) -> UserResponse {
        return try await get("auth/me", headers: authorization(with: refreshJwt))
    }

    func tenants(dct: Bool, tenantIds: [String], refreshJwt: String) async throws(DescopeError) -> TenantsResponse {
        return try await post("auth/me/tenants", headers: authorization(with: refreshJwt), body: [
            "dct": dct,
            "ids": tenantIds,
        ])
    }

    func refresh(refreshJwt: String) async throws(DescopeError) -> JWTResponse {
        return try await post("auth/refresh", headers: authorization(with: refreshJwt))
    }
    
    func migrate(externalToken: String) async throws(DescopeError) -> JWTResponse {
        return try await post("auth/refresh", body: [
            "externalToken": externalToken,
        ])
    }
    
    func logout(type: RevokeType, refreshJwt: String) async throws(DescopeError) {
        switch type {
        case .currentSession:
            try await post("auth/logout", headers: authorization(with: refreshJwt))
        case .allSessions:
            try await post("auth/logoutall", headers: authorization(with: refreshJwt))
        }
    }
    
    // MARK: - Shared
    
    static let sessionCookieName = "DS"
    static let refreshCookieName = "DSR"
    
    struct JWTResponse: JSONResponse, @unchecked Sendable {
        var sessionJwt: String?
        var refreshJwt: String?
        var user: UserResponse?
        var firstSeen: Bool?
        var externalPasskey: Bool?
        var cookieDomain: String?
        var cookieName: String?
        var sessionCookieName: String?
        var externalToken: String?
        var flowOutput: [String: Any]?

        // we enumerate the properties explicitly to skip over flowOutput, whose
        // arbitrary JSON object is populated separately in setValues below
        enum CodingKeys: String, CodingKey {
            case sessionJwt, refreshJwt, user, firstSeen, externalPasskey, cookieDomain, cookieName, sessionCookieName, externalToken
        }

        mutating func setValues(from data: Data, response: HTTPURLResponse) throws {
            guard let url = response.url, let fields = response.allHeaderFields as? [String: String] else { return }
            let cookies = HTTPCookie.cookies(withResponseHeaderFields: fields, for: url)
            try setValues(from: data, cookies: cookies, refreshCookieName: nil)
        }

        // The UserResponse decoding takes care of all fields except customAttributes,
        // and we also extract JWTs from the response or webpage cookies if the project
        // is configured to not return them in the response
        mutating func setValues(from data: Data, cookies: [HTTPCookie], refreshCookieName: String?) throws {
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
            if let dict = json["user"] as? [String: Any] {
                user?.setCustomAttributes(from: dict)
            }
            if let output = json["flowOutput"] as? [String: Any], !output.isEmpty {
                flowOutput = output
            }
            if sessionJwt == nil || sessionJwt == "" {
                let name = (sessionCookieName == "" ? nil : sessionCookieName) ?? DescopeClient.sessionCookieName
                sessionJwt = findTokenCookie(named: name, in: cookies)
            }
            if refreshJwt == nil || refreshJwt == "" {
                let name = (cookieName == "" ? nil : cookieName) ?? refreshCookieName ?? DescopeClient.refreshCookieName
                refreshJwt = findTokenCookie(named: name, in: cookies)
            }
        }
    }
    
    struct UserResponse: JSONResponse {
        // use a nested struct so we can let the compiler generate decoding for most members
        struct Fields: Decodable {
            var userId: String
            var loginIds: [String]
            var status: String
            var createdTime: Int
            var email: String?
            var verifiedEmail: Bool?
            var phone: String?
            var verifiedPhone: Bool?
            var name: String?
            var givenName: String?
            var middleName: String?
            var familyName: String?
            var picture: String?
            var roleNames: [String]
            var ssoAppIds: [String]
            var webauthn: Bool
            var password: Bool
            var TOTP: Bool
            var OAuth: [String: Bool]
            var SAML: Bool
            var SCIM: Bool
        }

        var fields: Fields
        var customAttributes: [String: Any] = [:]

        init(from decoder: Decoder) throws {
            fields = try Fields(from: decoder)
        }

        mutating func setValues(from data: Data, response: HTTPURLResponse) throws {
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
            setCustomAttributes(from: json)
        }

        mutating func setCustomAttributes(from dict: [String: Any]) {
            guard let attrs = dict["customAttributes"] as? [String: Any] else { return }
            customAttributes = attrs
        }
    }

    struct TenantsResponse: JSONResponse {
        struct Tenant: Decodable {
            var id: String
            var name: String
            var customAttributes: [String: Any] = [:]

            // we enumerate the properties explicitly to skip over the customAttributes
            enum CodingKeys: String, CodingKey {
                case id, name
            }
        }

        var tenants: [Tenant]

        mutating func setValues(from data: Data, response: HTTPURLResponse) throws {
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
            let objects = json["tenants"] as? [[String: Any]] ?? []
            guard objects.count == tenants.count else { throw DescopeError.decodeError.with(message: "Unexpected mismatch in number of tenants") }
            for (i, object) in objects.enumerated() {
                guard let attrs = object["customAttributes"] as? [String: Any] else { continue }
                tenants[i].customAttributes = attrs
            }
        }
    }

    struct MaskedAddress: JSONResponse {
        var maskedEmail: String?
        var maskedPhone: String?
    }
    
    struct LoginOptions {
        var stepup: Bool = false
        var mfa: Bool = false
        var customClaims: [String: Any] = [:]
        var revokeOtherSessions = false

        var dictValue: [String: Any?] {
            return [
                "stepup": stepup ? true : nil,
                "mfa": mfa ? true : nil,
                "customClaims": customClaims.isEmpty ? nil : customClaims,
                "revokeOtherSessions": revokeOtherSessions ? true : nil,
            ]
        }
    }
    
    // MARK: - Internal
    
    override var basePath: String {
        return "v1"
    }
    
    override var defaultHeaders: [String: String] {
        var headers = [
            "Authorization": "Bearer \(config.projectId)",
            "x-descope-sdk-name": "swift",
            "x-descope-sdk-version": DescopeSDK.version,
            "x-descope-platform-name": SystemInfo.osName,
            "x-descope-platform-version": SystemInfo.osVersion,
            "x-descope-device": SystemInfo.device,
            "x-descope-project-id": config.projectId,
            "x-descope-protocol-version": "2",
        ]
        if let appName = SystemInfo.appName, !appName.isEmpty {
            headers["x-descope-app-name"] = appName
        }
        if let appVersion = SystemInfo.appVersion, !appVersion.isEmpty {
            headers["x-descope-app-version"] = appVersion
        }
        return headers
    }
    
    override func errorForResponseData(_ data: Data) -> DescopeError? {
        return DescopeError(errorResponse: data)
    }
    
    private func authorization(with value: String?) -> [String: String] {
        guard let value else { return [:] }
        return ["Authorization": "Bearer \(config.projectId):\(value)"]
    }
}

func baseURLForProjectId(_ projectId: String) -> String {
    let prefix = "https://api"
    let suffix = "descope.com"
    guard projectId.count >= 32 else { return "\(prefix).\(suffix)" }
    let region = projectId.prefix(5).suffix(4)
    return "\(prefix).\(region).\(suffix)"
}

private extension SignUpDetails {
    var dictValue: [String: Any?] {
        return [
            "name": name,
            "phone": phone,
            "email": email,
            "givenName": givenName,
            "middleName": middleName,
            "familyName": familyName,
        ]
    }
}

private extension DeliveryMethod {
    func ensurePhoneMethod() throws(DescopeError) {
        if self != .sms && self != .whatsapp {
            throw DescopeError.invalidArguments.with(message: "Update phone can be done using SMS or WhatsApp only")
        }
    }
}

private func findTokenCookie(named name: String, in cookies: [HTTPCookie]) -> String? {
    // keep only cookies matching the required name
    let cookies = cookies.filter { name.caseInsensitiveCompare($0.name) == .orderedSame }
    guard !cookies.isEmpty else { return nil }

    // try to make a deterministic choice between cookies by looking for the best matching token
    let tokens = cookies.compactMap { try? Token(jwt: $0.value) }.sorted { a, b in
        guard a.isExpired == b.isExpired else { return !a.isExpired }
        return a.issuedAt > b.issuedAt
    }

    // try to find the best match by prioritizing the newest non-expired token
    guard let token = tokens.first else { return nil }

    return token.jwt
}
