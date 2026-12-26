import Foundation
import UserNotifications

/// The notification at the end of the break (engineering-spec 3.10). iOS shows it only while the app is not open, because the
/// app never asks for anything else.
@MainActor
final class BreakNotice: BreakNotifying {
    private let center = UNUserNotificationCenter.current()
    private let id = "break"  // always the same one, so a new plan takes the place of the old

    func askOnce(whenDone: @escaping () -> Void) {
        Task {
            do {
                _ = try await center.requestAuthorization(options: [.alert, .sound])  // iOS shows its box only the first time
            } catch {
                AudioSession.log.error("Could not ask for notifications: \(error.localizedDescription)")
            }
            whenDone()
        }
    }

    func plan(_ text: String, in seconds: TimeInterval) {
        let content = UNMutableNotificationContent()
        content.body = text
        content.sound = .default  // [P]
        // Seconds and not a date: if someone sets the clock of the phone, the break still takes as long.
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        // It fails when the user refused notifications, or was not asked yet. Then there is none, and the break works without it.
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger), withCompletionHandler: nil)
    }

    func remove() {
        center.removePendingNotificationRequests(withIdentifiers: [id])
        center.removeDeliveredNotifications(withIdentifiers: [id])
    }
}
