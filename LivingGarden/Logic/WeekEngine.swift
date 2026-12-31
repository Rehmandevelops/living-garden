import Foundation

// MARK: - WeekEngine
//
// All pregnancy date maths in one place. Foundation-only on purpose:
// the widget target compiles this file too, so the home-screen widget
// and the app can never disagree about the current week.
//
// Timezone safety: every calculation is done in whole calendar days
// via `Calendar.startOfDay` + `dateComponents([.day], …)`, never by
// dividing seconds by 86,400. That keeps results correct across DST
// changes and when the user travels between timezones — a due date is
// a calendar day, not a moment in time.

public enum WeekEngine {

    /// Length of a full-term pregnancy used for dating: 280 days
    /// (40 weeks) from the first day of the last period.
    public static let fullTermDays = 280

    /// Gestational age is clamped to 0…294 days (42 weeks + 0 days).
    /// Before the start it reads 0w0d; past 42 weeks it stays at
    /// 42w0d rather than counting up forever. The UI decides how to
    /// present "past your due date" — this only reports the age.
    public static let maxGestationalDays = 294

    /// Whole calendar days from `start` to `end` (end − start),
    /// ignoring time of day. Negative if `end` is before `start`.
    public static func dayDifference(from start: Date, to end: Date, calendar: Calendar = .current) -> Int {
        let startDay = calendar.startOfDay(for: start)
        let endDay = calendar.startOfDay(for: end)
        return calendar.dateComponents([.day], from: startDay, to: endDay).day ?? 0
    }

    /// Gestational age on a given day, derived from the due date.
    ///
    /// On the due date itself this is exactly 40w0d (280 days).
    /// `totalDays` is clamped to 0…294; `weeks`/`days` split it.
    public static func gestationalAge(
        dueDate: Date,
        on date: Date = Date(),
        calendar: Calendar = .current
    ) -> (weeks: Int, days: Int, totalDays: Int) {
        let daysUntilDue = dayDifference(from: date, to: dueDate, calendar: calendar)
        let rawTotal = fullTermDays - daysUntilDue
        let total = min(max(rawTotal, 0), maxGestationalDays)
        return (weeks: total / 7, days: total % 7, totalDays: total)
    }

    /// Canonical form of a due date: midday (12:00) of that calendar
    /// day in `calendar`. A due date is a calendar day, not a moment:
    /// stored at start-of-day in Karachi (UTC+5) it is still the
    /// previous evening in London, so reading it there shifted the
    /// week by a day. Midday keeps the same calendar day across
    /// timezone changes of up to ±12 hours, and `startOfDay` in
    /// `dayDifference` still yields exact whole-day maths.
    public static func normalizedDueDate(_ date: Date, calendar: Calendar = .current) -> Date {
        let start = calendar.startOfDay(for: date)
        return calendar.date(byAdding: .hour, value: 12, to: start) ?? start
    }

    /// Due date from the first day of the last menstrual period:
    /// LMP + 280 calendar days, canonicalised to midday (see
    /// `normalizedDueDate`).
    public static func dueDate(fromLMP lmp: Date, calendar: Calendar = .current) -> Date {
        let start = calendar.startOfDay(for: lmp)
        let due = calendar.date(byAdding: .day, value: fullTermDays, to: start) ?? start
        return normalizedDueDate(due, calendar: calendar)
    }

    /// Due date from a scan: on `scanDate` the pregnancy measured
    /// `weeks` + `days`, so the due date is the remaining days of the
    /// 280-day term after the scan day, canonicalised to midday.
    /// Out-of-range inputs are clamped (weeks 0…42, days 0…6) rather
    /// than producing a nonsensical date.
    public static func dueDate(
        scanDate: Date,
        weeks: Int,
        days: Int,
        calendar: Calendar = .current
    ) -> Date {
        let clampedWeeks = min(max(weeks, 0), 42)
        let clampedDays = min(max(days, 0), 6)
        let measuredDays = min(clampedWeeks * 7 + clampedDays, maxGestationalDays)
        let remaining = fullTermDays - measuredDays
        let start = calendar.startOfDay(for: scanDate)
        let due = calendar.date(byAdding: .day, value: remaining, to: start) ?? start
        return normalizedDueDate(due, calendar: calendar)
    }

    /// Trimester for a gestational week, following the NHS
    /// week-by-week guide's sections (weeks 4–12 / 13–27 / 28–41):
    /// 1 up to week 12, 2 for weeks 13–27, 3 from week 28.
    public static func trimester(weeks: Int) -> Int {
        switch weeks {
        case ..<13: return 1
        case 13...27: return 2
        default: return 3
        }
    }

    /// Whole calendar days from `date` until the due date.
    /// 0 on the due date and stays 0 afterwards (never negative) —
    /// use `gestationalAge` if you need to show overdue days.
    public static func daysRemaining(
        dueDate: Date,
        on date: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        max(0, dayDifference(from: date, to: dueDate, calendar: calendar))
    }
}
