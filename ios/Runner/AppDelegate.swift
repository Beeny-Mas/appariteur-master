import UIKit
import Flutter
import UserNotifications
import flutter_downloader

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Doit etre fait AVANT l'enregistrement des plugins : firebase_messaging
    // conserve le delegue existant et lui transmet les callbacks, ce qui permet
    // a flutter_local_notifications d'afficher / recevoir les taps au premier plan.
    UNUserNotificationCenter.current().delegate = self

    GeneratedPluginRegistrant.register(with: self)
    FlutterDownloaderPlugin.setPluginRegistrantCallback(registerPlugins)

    // Enregistrement APNs : indispensable pour que FCM obtienne un token iOS.
    application.registerForRemoteNotifications()

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

private func registerPlugins(registry: FlutterPluginRegistry) {
    if !registry.hasPlugin("FlutterDownloaderPlugin") {
        if let registrar = registry.registrar(forPlugin: "FlutterDownloaderPlugin") {
            FlutterDownloaderPlugin.register(with: registrar)
        }
    }
}
