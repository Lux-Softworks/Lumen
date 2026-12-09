import SwiftUI
import UIKit
import os
@main
struct LumenApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var bootstrap = AppBootstrap.shared

    init() {
        AppBootstrap.shared.start()
    }

    var body: some Scene {
        WindowGroup {
            BrowserView()
                .environmentObject(bootstrap)
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        DispatchQueue.global(qos: .utility).async {
            URLCache.shared = URLCache(
                memoryCapacity: 32 * 1024 * 1024,
                diskCapacity: 256 * 1024 * 1024
            )
        }
        KeyboardWarmup.shared.start()
        KeyboardWarmup.shared.whenWarmed {
            LaunchIntro.shared.keyboardWarmed()
        }

        return true
    }

    func application(
        _ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        return .portrait
    }
}
