import UIKit
import Flutter
import ReplayKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var broadcastPicker: RPSystemBroadcastPickerView?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    dummyMethodToEnforceBundling();
    UNUserNotificationCenter.current().delegate = self
    registerBroadcastChannel()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
    
  public func dummyMethodToEnforceBundling() {
      dummy_method_to_enforce_bundling();
    session_get_rgba(nil, 0);
  }

  // Sem isto o iOS esconde a notificação com ID e senha enquanto o app está aberto.
  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    completionHandler([.alert, .sound])
  }

  private func registerBroadcastChannel() {
    guard let messenger = registrar(forPlugin: "ConnectEaseBroadcast")?.messenger() else { return }
    let channel = FlutterMethodChannel(name: "connectease/broadcast", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "start", let self = self else {
        result(FlutterMethodNotImplemented)
        return
      }
      self.startBroadcast(result)
    }
  }

  private func startBroadcast(_ result: @escaping FlutterResult) {
    #if targetEnvironment(simulator)
    result("simulator")
    #else
    // O ID e a senha só chegam por notificação: sem a permissão, transmitir não serve.
    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
      DispatchQueue.main.async {
        guard granted else {
          result("notifications-denied")
          return
        }
        result(self.openBroadcastPicker() ? "started" : "unavailable")
      }
    }
    #endif
  }

  // A Apple não tem API para abrir o seletor por código; o toque vai para o botão interno da view.
  private func openBroadcastPicker() -> Bool {
    guard let bundleId = Bundle.main.bundleIdentifier else { return false }
    let picker = RPSystemBroadcastPickerView(frame: CGRect(x: 0, y: 0, width: 44, height: 44))
    picker.preferredExtension = bundleId + ".broadcast"
    picker.showsMicrophoneButton = false
    guard let button = picker.subviews.compactMap({ $0 as? UIButton }).first else { return false }
    broadcastPicker = picker
    button.sendActions(for: .touchUpInside)
    return true
  }
}
