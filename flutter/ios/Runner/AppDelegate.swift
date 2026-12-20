import AuthenticationServices
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let accountBrowser = AccountBrowser()

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "TypeFreeAccountBrowser")
    else { return }
    let channel = FlutterMethodChannel(
      name: "pro.typefree.app/account_browser", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler(accountBrowser.handle)
  }
}

private final class AccountBrowser: NSObject, ASWebAuthenticationPresentationContextProviding {
  private var session: ASWebAuthenticationSession?
  private var anchor: ASPresentationAnchor?

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "authenticate" else {
      result(FlutterMethodNotImplemented)
      return
    }
    guard session == nil,
      let rawUrl = call.arguments as? String, let url = URL(string: rawUrl),
      url.scheme == "https", url.host != nil,
      let window = UIApplication.shared.connectedScenes
        .compactMap({ $0 as? UIWindowScene })
        .first(where: { $0.activationState == .foregroundActive })?.keyWindow
    else {
      result(unavailable)
      return
    }

    anchor = window
    let authentication = ASWebAuthenticationSession(
      url: url, callbackURLScheme: "pro.typefree.app"
    ) { [weak self] callback, error in
      DispatchQueue.main.async {
        self?.session = nil
        self?.anchor = nil
        if let callback {
          result(callback.absoluteString)
        } else if (error as? ASWebAuthenticationSessionError)?.code == .canceledLogin {
          result(nil)
        } else {
          result(self?.unavailable)
        }
      }
    }
    authentication.presentationContextProvider = self
    session = authentication
    if !authentication.start() {
      session = nil
      anchor = nil
      result(unavailable)
    }
  }

  func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
    // The window is retained for the duration of the authentication session.
    return anchor ?? ASPresentationAnchor()
  }

  private var unavailable: FlutterError {
    FlutterError(code: "account_browser_unavailable", message: nil, details: nil)
  }
}
