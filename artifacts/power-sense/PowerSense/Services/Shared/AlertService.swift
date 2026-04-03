import Foundation
import UserNotifications
import Combine

// MARK: - Alert Service (cross-platform)

final class AlertService {
    static let shared = AlertService()

    private var hasRequestedPermission = false
    private let notificationCenter = UNUserNotificationCenter.current()

    private init() {}

    // MARK: - Request Permission

    func requestPermission() {
        guard !hasRequestedPermission else { return }
        hasRequestedPermission = true
        notificationCenter.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                print("Notification permission error: \(error)")
            }
        }
    }

    // MARK: - Trigger notification with dedup

    private var lastNotificationTimes: [String: Date] = [:]
    private let minInterval: TimeInterval = 300 // 5 min cooldown per category

    func triggerNotification(title: String, body: String) {
        let key = title
        if let last = lastNotificationTimes[key],
           Date().timeIntervalSince(last) < minInterval {
            return
        }
        lastNotificationTimes[key] = Date()

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: trigger
        )

        notificationCenter.add(request) { error in
            if let error = error {
                print("Notification scheduling error: \(error)")
            }
        }
    }
}
