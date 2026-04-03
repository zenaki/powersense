import Foundation

#if os(iOS)
import UIKit
import BackgroundTasks

class AppDelegate: NSObject, UIApplicationDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        iOSBackgroundTaskService.shared.registerBackgroundTask()
        AlertService.shared.requestPermission()
        PersistenceController.shared.pruneOldSnapshots()
        return true
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
        iOSBackgroundTaskService.shared.scheduleBackgroundRefresh()
        PersistenceController.shared.save()
    }

    func applicationWillTerminate(_ application: UIApplication) {
        PersistenceController.shared.save()
    }
}

#endif

#if os(macOS)
import AppKit

class AppDelegate: NSObject, NSApplicationDelegate {

    func applicationDidFinishLaunching(_ notification: Notification) {
        AlertService.shared.requestPermission()
        PersistenceController.shared.pruneOldSnapshots()
    }

    func applicationWillTerminate(_ notification: Notification) {
        PersistenceController.shared.save()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}
#endif
