import Foundation

/// Builds a plain-text summary the user can share with their care team.
/// Generated entirely on device; the user chooses where it goes.
enum ExportService {

    static func summary(
        profile: PregnancyProfile?,
        logs: [LogEntry],
        appointments: [Appointment],
        questions: [DoctorQuestion],
        kickSessions: [KickSession],
        contractionSessions: [ContractionSession]
    ) -> String {
        var lines: [String] = []
        lines.append("Living Garden — pregnancy summary")
        lines.append("Generated \(Date().formatted(date: .abbreviated, time: .shortened))")
        lines.append("")

        if let profile {
            if !profile.displayName.isEmpty {
                lines.append("Name: \(profile.displayName)")
            }
            lines.append("Due date: \(profile.dueDate.formatted(date: .abbreviated, time: .omitted))")
            lines.append("Dating method: \(datingMethodText(profile.datingMethod))")
            if let week = currentWeek(dueDate: profile.dueDate) {
                lines.append("Current week: \(week)")
            }
        } else {
            lines.append("No profile set up yet.")
        }
        lines.append("")

        let upcoming = appointments
            .filter { $0.date >= Date() }
            .sorted { $0.date < $1.date }
        lines.append("Upcoming appointments (\(upcoming.count))")
        if upcoming.isEmpty {
            lines.append("- None recorded")
        } else {
            for appointment in upcoming {
                var line = "- \(appointment.date.formatted(date: .abbreviated, time: .shortened)) — \(appointment.title)"
                if !appointment.location.isEmpty {
                    line += " (\(appointment.location))"
                }
                lines.append(line)
                if !appointment.notes.isEmpty {
                    lines.append("  Notes: \(appointment.notes)")
                }
            }
        }
        lines.append("")

        let unasked = questions.filter { !$0.isAsked }
        lines.append("Questions to ask (\(unasked.count))")
        if unasked.isEmpty {
            lines.append("- None recorded")
        } else {
            for question in unasked {
                lines.append("- \(question.text)")
            }
        }
        lines.append("")

        let recentLogs = logs.sorted { $0.date > $1.date }.prefix(30)
        lines.append("Recent daily logs (\(recentLogs.count) shown)")
        if recentLogs.isEmpty {
            lines.append("- None recorded")
        } else {
            for log in recentLogs {
                var parts: [String] = []
                if !log.symptoms.isEmpty {
                    parts.append(log.symptoms.joined(separator: ", "))
                }
                if let weight = log.weightKg {
                    parts.append(String(format: "%.1f kg", weight))
                }
                if let mood = log.mood {
                    parts.append("mood \(mood)/5 (\(moodText(mood)))")
                }
                if !log.note.isEmpty {
                    parts.append(log.note)
                }
                let detail = parts.isEmpty ? "Logged" : parts.joined(separator: " · ")
                lines.append("- \(log.date.formatted(date: .abbreviated, time: .omitted)): \(detail)")
            }
        }
        lines.append("")

        let recentKicks = kickSessions.sorted { $0.date > $1.date }.prefix(10)
        lines.append("Movement counting sessions (\(recentKicks.count) shown)")
        if recentKicks.isEmpty {
            lines.append("- None recorded")
        } else {
            for session in recentKicks {
                lines.append("- \(session.date.formatted(date: .abbreviated, time: .shortened)): \(session.count) movements in \(durationText(session.durationSeconds))")
            }
        }
        lines.append("")

        let recentContractions = contractionSessions.sorted { $0.date > $1.date }.prefix(10)
        lines.append("Contraction timing sessions (\(recentContractions.count) shown)")
        if recentContractions.isEmpty {
            lines.append("- None recorded")
        } else {
            for session in recentContractions {
                lines.append("- \(session.date.formatted(date: .abbreviated, time: .shortened)): \(session.count) contractions, average length \(durationText(session.averageDurationSeconds)), average interval \(durationText(session.averageIntervalSeconds))")
            }
        }
        lines.append("")
        lines.append("This summary is a personal record from the Living Garden app. It is not a medical record and does not assess health. Please discuss any concerns with your doctor, midwife, or maternity unit.")

        return lines.joined(separator: "\n")
    }

    // MARK: - Helpers

    private static func datingMethodText(_ method: DatingMethod) -> String {
        switch method {
        case .lastPeriod: return "Last period"
        case .scan: return "Dating scan"
        case .dueDate: return "Due date given by care team"
        }
    }

    private static func moodText(_ mood: Int) -> String {
        switch mood {
        case 1: return "low"
        case 2: return "a little low"
        case 3: return "steady"
        case 4: return "good"
        case 5: return "bright"
        default: return "\(mood)"
        }
    }

    private static func durationText(_ seconds: Int) -> String {
        if seconds < 60 {
            return "\(seconds)s"
        }
        let minutes = seconds / 60
        let remainder = seconds % 60
        if remainder == 0 {
            return "\(minutes) min"
        }
        return "\(minutes) min \(remainder)s"
    }

    private static func currentWeek(dueDate: Date) -> Int? {
        let calendar = Calendar.current
        let daysRemaining = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: Date()),
            to: calendar.startOfDay(for: dueDate)
        ).day ?? 0
        let gestationalDays = 280 - daysRemaining
        guard gestationalDays >= 0 else { return nil }
        return min(42, gestationalDays / 7 + 1)
    }
}
