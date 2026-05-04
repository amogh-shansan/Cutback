import Combine
import Foundation
import UserNotifications

@MainActor
final class RemindersManager: ObservableObject {
    @Published var isAuthorized = false
    @Published var pendingAuthorization = false

    private let center = UNUserNotificationCenter.current()

    func checkAuthorization() async {
        let settings = await center.notificationSettings()
        isAuthorized = settings.authorizationStatus == .authorized
    }

    func requestAuthorization() async -> Bool {
        pendingAuthorization = true
        defer { pendingAuthorization = false }

        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            isAuthorized = granted
            return granted
        } catch {
            return false
        }
    }

    func scheduleReminders(times: [ReminderTime], trackCigarettes: Bool, trackCoffee: Bool) async {
        center.removeAllPendingNotificationRequests()

        guard isAuthorized else { return }

        for reminderTime in times {
            var dateComponents = DateComponents()
            dateComponents.hour = reminderTime.hour
            dateComponents.minute = reminderTime.minute

            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)

            let content = UNMutableNotificationContent()
            content.title = "Cutback Check-in"
            content.body = reminderBody(trackCigarettes: trackCigarettes, trackCoffee: trackCoffee, hour: reminderTime.hour)
            content.sound = .default

            let request = UNNotificationRequest(
                identifier: "cutback.reminder.\(reminderTime.id.uuidString)",
                content: content,
                trigger: trigger
            )

            try? await center.add(request)
        }
    }

    func cancelAllReminders() {
        center.removeAllPendingNotificationRequests()
    }

    private func reminderBody(trackCigarettes: Bool, trackCoffee: Bool, hour: Int) -> String {
        let habits: String
        if trackCigarettes && trackCoffee {
            habits = "cigarettes and coffee"
        } else if trackCigarettes {
            habits = "cigarettes"
        } else {
            habits = "coffee"
        }

        if hour < 12 {
            return "Good morning! Ready to track your \(habits) today?"
        } else if hour < 17 {
            return "How's your day going? Don't forget to log your \(habits)."
        } else {
            return "Evening check-in: How did you do with \(habits) today?"
        }
    }
}
