import SwiftUI

// MARK: - App Entry Point (cross-platform)

@main
struct PowerSenseApp: App {

    #if os(macOS)
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    #endif

    #if os(iOS)
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    #endif

    let persistenceController = PersistenceController.shared

    var body: some Scene {
        #if os(macOS)
        WindowGroup {
            macOSRootView()
                .environment(\.managedObjectContext, persistenceController.context)
                .frame(minWidth: 900, minHeight: 600)
        }
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
        #else
        WindowGroup {
            iOSContentView()
                .environment(\.managedObjectContext, persistenceController.context)
        }
        #endif
    }
}
