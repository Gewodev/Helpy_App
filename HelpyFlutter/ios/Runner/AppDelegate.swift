import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "com.helpy/launcher",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      guard call.method == "openUrl",
            let args = call.arguments as? [String: Any],
            let raw = (args["url"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
            Self.isAllowedMusicUrl(raw),
            let url = URL(string: raw) else {
        result(false)
        return
      }
      UIApplication.shared.open(url, options: [:]) { opened in
        result(opened)
      }
    }
  }

  private static func isAllowedMusicUrl(_ raw: String) -> Bool {
    if raw.hasPrefix("spotify:") && raw.count > "spotify:".count && !raw.contains(" ") {
      return true
    }
    guard let components = URLComponents(string: raw), components.scheme == "https" else {
      return false
    }
    return components.host == "open.spotify.com" || components.host == "music.youtube.com"
  }
}
