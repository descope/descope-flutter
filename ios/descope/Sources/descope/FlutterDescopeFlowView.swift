import UIKit
import Flutter

public class FlutterDescopeFlowViewFactory: NSObject, FlutterPlatformViewFactory {
    private let messenger: FlutterBinaryMessenger

    public init(messenger: FlutterBinaryMessenger) {
        self.messenger = messenger
        super.init()
    }

    public func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
        return FlutterDescopeFlowView(frame: frame, viewIdentifier: viewId, arguments: args, binaryMessenger: messenger)
    }

    public func createArgsCodec() -> (FlutterMessageCodec & NSObjectProtocol) {
        return FlutterStandardMessageCodec.sharedInstance()
    }
}

final class FlutterDescopeFlowView: NSObject, FlutterPlatformView {
    private var flowView: DescopeFlowViewWrapper
    private let channel: FlutterMethodChannel

    init(frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?, binaryMessenger messenger: FlutterBinaryMessenger) {
        let channelName = "com.descope.flow/view_\(viewId)"
        channel = FlutterMethodChannel(name: channelName, binaryMessenger: messenger)

        flowView = DescopeFlowViewWrapper()
        flowView.channel = channel
        super.init()

        let config = args as? [String: Any] ?? [:]
        flowView.start(config)
    }

    func view() -> UIView {
        flowView
    }
}

class DescopeFlowViewWrapper: DescopeFlowView, DescopeFlowViewDelegate {
    var channel: FlutterMethodChannel? {
      didSet {
        channel?.setMethodCallHandler(handleMethodCall)
      }
    }

    private var hostSession: DescopeSession?

    func start(_ config: [String : Any]) {
        delegate = self
        guard let url = config["url"] as? String else { return }
        guard let sdkVersion = config["sdkVersion"] as? String else { return }

        hostSession = makeHostSession(from: config["session"] as? [String: Any])

        let descopeFlow = DescopeFlow(url: url)
        if let oauthNativeProvider = config["iosOAuthNativeProvider"] as? String {
            descopeFlow.oauthNativeProvider = OAuthProvider(stringLiteral: oauthNativeProvider)
        }
        if let magicLinkRedirect = config["magicLinkRedirect"] as? String {
            descopeFlow.magicLinkRedirect = magicLinkRedirect
        }
        if let clientInputs = config["clientInputs"] as? [String: Any] {
            descopeFlow.clientInputs = clientInputs
        }

        descopeFlow.hooks = [
            .runJavaScript(on: .loaded, code: """
                window.descopeBridge.hostInfo.sdkName = 'flutter'
                window.descopeBridge.hostInfo.sdkVersion = '\(sdkVersion)'
            """),
        ]

        descopeFlow.sessionProvider = { [weak self] in self?.hostSession }

        start(flow: descopeFlow)
    }

    // Method call handler for incoming calls from Dart
    private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "resumeFromDeepLink":
            resumeFromDeepLink(call: call, result: result)
        case "updateSession":
            updateSession(call: call, result: result)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func resumeFromDeepLink(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any], let urlString = args["url"] as? String, let url = URL(string: urlString) else { return result(FlutterError(code: "MISSINGARGS", message: "'url' is required for resumeFromDeepLink", details: nil)) }
        Descope.handleURL(url)
        result(urlString)
    }

    private func updateSession(call: FlutterMethodCall, result: @escaping FlutterResult) {
        hostSession = makeHostSession(from: call.arguments as? [String: Any])
        result(nil)
    }

    private func makeHostSession(from dict: [String: Any]?) -> DescopeSession? {
        guard let dict,
              let sessionJwt = dict["sessionJwt"] as? String,
              let refreshJwt = dict["refreshJwt"] as? String,
              !sessionJwt.isEmpty, !refreshJwt.isEmpty else { return nil }
        return try? DescopeSession(sessionJwt: sessionJwt, refreshJwt: refreshJwt, user: .placeholder)
    }

    // DescopeFlowViewDelegate

    func flowViewDidUpdateState(_ flowView: DescopeFlowView, to state: DescopeFlowState, from previous: DescopeFlowState) {
        // currently not implemented
    }

    func flowViewDidBecomeReady(_ flowView: DescopeFlowView) {
        self.channel?.invokeMethod("onReady", arguments: nil)
    }

    func flowViewDidInterceptNavigation(_ flowView: DescopeFlowView, url: URL, external: Bool) {
        UIApplication.shared.open(url)
    }

    func flowViewDidFail(_ flowView: DescopeFlowView, error: DescopeError) {
        var errorInfo: [String: Any] = [
            "code": error.code,
            "desc": error.desc,
        ]
        if let message = error.message {
            errorInfo["message"] = message
        }
        if let traceId = error.traceId {
            errorInfo["traceId"] = traceId
        }
        self.channel?.invokeMethod("onError", arguments: errorInfo)
    }

    func flowViewDidFinish(_ flowView: DescopeFlowView, response: AuthenticationResponse) {
        guard let encodedObject = try? JSONEncoder().encode(response), let encoded = String(bytes: encodedObject, encoding: .utf8) else { return }
        guard var dict = try? JSONSerialization.jsonObject(with: encodedObject) as? [String: Any] else { return }

        // Adjustments to match expected Flutter format
        dict.replaceKey(oldKey: "isFirstAuthentication", newKey: "firstSeen")
        dict.replaceKey(oldKey: "isExternalPasskey", newKey: "externalPasskey")
        guard var user = dict["user"] as? [String: Any] else { return }
        user.replaceKey(oldKey: "createdAt", newKey: "createdTime")
        user.replaceKey(oldKey: "isVerifiedEmail", newKey: "verifiedEmail")
        user.replaceKey(oldKey: "isVerifiedPhone", newKey: "verifiedPhone")
        let authentication = user["authentication"] as? [String: Any] ?? [:]
        let authorization = user["authorization"] as? [String: Any] ?? [:]
        user["password"] = authentication["password"] as? Bool ?? false
        user["roleNames"] = authorization["roles"] as? [String] ?? []
        user["ssoAppIds"] = authorization["ssoAppIds"] as? [String] ?? []
        if let value = authentication["oauth"] as? [String] {
            user["OAuth"] = value.reduce(into: [:]) { result, element in
                result[element] = true
            }
        } else {
            user["OAuth"] = [:]
        }

        // custom attributes are serialized as a JSON string
        if let value = user["customAttributes"] as? String, let json = try? JSONSerialization.jsonObject(with: Data(value.utf8)) {
            user["customAttributes"] = json as? [String: Any] ?? [:]
        } else {
            user["customAttributes"] = [:]
        }

        // flow output is serialized as a JSON string, and is omitted when empty
        if let value = dict["flowOutput"] as? String, let json = try? JSONSerialization.jsonObject(with: Data(value.utf8)) {
            dict["flowOutput"] = json as? [String: Any] ?? [:]
        } else {
            dict.removeValue(forKey: "flowOutput")
        }

        dict["user"] = user
        self.channel?.invokeMethod("onSuccess", arguments: dict)
    }

}

private extension [String: Any] {
    mutating func replaceKey(oldKey: String, newKey: String) {
        if let value = removeValue(forKey: oldKey) {
            self[newKey] = value
        }
    }
}
