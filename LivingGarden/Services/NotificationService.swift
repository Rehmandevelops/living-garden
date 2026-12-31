import Foundation
import UserNotifications

/// Local appointment reminders only. Nothing leaves the device.
///
/// Discreet mode is the privacy promise of this app: the notification says
/// nothing about pregnancy, the appointment title, or the location, so a
/// lock-screen glance reveals nothing.
enum NotificationService {

    /// Registered on first use. `GardenStore.pauseTracking()` and
    /// `deleteAll()` post `.gardenPauseTracking` — every pending
    /// reminder is cancelled immediately, whichever screen paused.
    /// Resuming rebuilds reminders for upcoming appointments.
    private static let pauseResumeObservers: [NSObjectProtocol] = {
        let center = NotificationCenter.default
        let pause = center.addObserver(
            forName: .gardenPauseTracking, object: nil, queue: .main
        ) { _ in
            cancelAll()
        }
        let resume = center.addObserver(
            forName: .gardenResumeTracking, object: nil, queue: .main
        ) { notification in
            guard let store = notification.object as? GardenStore else { return }
            Task { @MainActor in
                await rescheduleAll(
                    appointments: store.appointments,
                    discreet: store.discreetNotifications)
            }
        }
        return [pause, resume]
    }()

    private static func identifier(for appointmentID: UUID) -> String {
        "livinggarden.appointment.\(appointmentID.uuidString)"
    }

    /// Ask for permission. Returns whether notifications are authorised.
    static func requestAuthorization() async -> Bool {
        _ = pauseResumeObservers // ensure pause/resume handling is registered
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied:
            return false
        case .notDetermined:
            do {
                return try await center.requestAuthorization(options: [.alert, .sound, .badge])
            } catch {
                return false
            }
        @unknown default:
            return false
        }
    }

    static func authorizationGranted() async -> Bool {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        default:
            return false
        }
    }

    /// Schedule (or reschedule) the reminder for one appointment.
    ///
    /// Fires the day before the appointment, or one hour before when the
    /// appointment is sooner than that. Past appointments get no reminder.
    /// Returns true when a reminder is now pending.
    @discardableResult
    static func scheduleAppointmentReminder(for appointment: Appointment, discreet: Bool) async -> Bool {
        let center = UNUserNotificationCenter.current()
        let id = identifier(for: appointment.id)
        center.removePendingNotificationRequests(withIdentifiers: [id])

        guard appointment.reminderEnabled, appointment.date > Date() else { return false }
        guard await requestAuthorization() else { return false }

        let now = Date()
        let dayBefore = appointment.date.addingTimeInterval(-24 * 60 * 60)
        let hourBefore = appointment.date.addingTimeInterval(-60 * 60)
        let fireDate: Date
        if dayBefore > now {
            fireDate = dayBefore
        } else if hourBefore > now {
            fireDate = hourBefore
        } else {
            return false
        }

        let content = UNMutableNotificationContent()
        let timeText = appointment.date.formatted(date: .abbreviated, time: .shortened)
        if discreet {
            // No pregnancy reveal, no title, no location.
            content.title = "Reminder"
            content.body = "You have something coming up: \(timeText)."
        } else {
            content.title = appointment.title.isEmpty ? "Appointment" : appointment.title
            if appointment.location.isEmpty {
                content.body = timeText
            } else {
                content.body = "\(timeText) · \(appointment.location)"
            }
        }
        content.sound = .default
        content.threadIdentifier = "livinggarden.reminders"

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        do {
            try await center.add(request)
            return true
        } catch {
            return false
        }
    }

    static func cancelAppointmentReminder(id: UUID) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [identifier(for: id)])
    }

    /// Cancel every pending reminder. Used when tracking is paused
    /// (including after a loss) and when all data is deleted.
    static func cancelAll() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }

    /// Rebuild all reminders, e.g. after the discreet-notifications
    /// setting changes so pending notifications match the new wording.
    static func rescheduleAll(appointments: [Appointment], discreet: Bool) async {
        for appointment in appointments where appointment.reminderEnabled {
            await scheduleAppointmentReminder(for: appointment, discreet: discreet)
        }
    }
}
