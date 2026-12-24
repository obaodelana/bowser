import Flutter
import GameController
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var keyboardChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "bowser/hardware_keyboard",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      if call.method == "isConnected" {
        if #available(iOS 14.0, *) {
          result(GCKeyboard.coalesced != nil)
        } else {
          result(false)
        }
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
    keyboardChannel = channel
    if #available(iOS 14.0, *) {
      let center = NotificationCenter.default
      center.addObserver(
        self,
        selector: #selector(hardwareKeyboardChanged),
        name: .GCKeyboardDidConnect,
        object: nil
      )
      center.addObserver(
        self,
        selector: #selector(hardwareKeyboardChanged),
        name: .GCKeyboardDidDisconnect,
        object: nil
      )
    }
  }

  @objc private func hardwareKeyboardChanged() {
    if #available(iOS 14.0, *) {
      keyboardChannel?.invokeMethod("onChanged", arguments: GCKeyboard.coalesced != nil)
    }
  }
}
