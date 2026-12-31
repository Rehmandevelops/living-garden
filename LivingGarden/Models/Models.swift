import Foundation

// MARK: - Living Garden data models
//
// Plain Codable value types. Everything is stored on-device only
// (see GardenStore); there is no account and no network sync in v1.
// All memberwise initialisers are usable from Views/Services, and most
// fields have sensible defaults so call sites stay short.

/// How the due date was worked out during onboarding.
public enum DatingMethod: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case lastPeriod
    case scan
    case dueDate
}

/// The pregnancy the garden is growing for. `dueDate` is the single
/// source of truth for week maths (see WeekEngine); the other fields
/// remember how it was derived so onboarding can be revisited.
public struct PregnancyProfile: Codable, Equatable, Hashable, Sendable {
    public var dueDate: Date
    public var datingMethod: DatingMethod
    public var lastPeriodDate: Date?
    public var scanDate: Date?
    public var scanWeeks: Int
    public var scanDays: Int
    public var displayName: String

    public init(
        dueDate: Date,
        datingMethod: DatingMethod,
        lastPeriodDate: Date? = nil,
        scanDate: Date? = nil,
        scanWeeks: Int = 0,
        scanDays: Int = 0,
        displayName: String = ""
    ) {
        self.dueDate = dueDate
        self.datingMethod = datingMethod
        self.lastPeriodDate = lastPeriodDate
        self.scanDate = scanDate
        self.scanWeeks = scanWeeks
        self.scanDays = scanDays
        self.displayName = displayName
    }
}

/// One day's journal entry: symptoms picked from a list, optional
/// weight/mood, and a free-text note. This is a personal log only —
/// the app never interprets it medically.
public struct LogEntry: Codable, Identifiable, Equatable, Hashable, Sendable {
    public var id: UUID
    public var date: Date
    public var symptoms: [String]
    public var weightKg: Double?
    public var mood: Int?
    public var note: String

    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        symptoms: [String] = [],
        weightKg: Double? = nil,
        mood: Int? = nil,
        note: String = ""
    ) {
        self.id = id
        self.date = date
        self.symptoms = symptoms
        self.weightKg = weightKg
        self.mood = mood
        self.note = note
    }
}

/// An antenatal appointment the user added themselves.
public struct Appointment: Codable, Identifiable, Equatable, Hashable, Sendable {
    public var id: UUID
    public var date: Date
    public var title: String
    public var location: String
    public var notes: String
    public var reminderEnabled: Bool

    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        title: String = "",
        location: String = "",
        notes: String = "",
        reminderEnabled: Bool = true
    ) {
        self.id = id
        self.date = date
        self.title = title
        self.location = location
        self.notes = notes
        self.reminderEnabled = reminderEnabled
    }
}

/// A question to ask the midwife/doctor at the next appointment.
public struct DoctorQuestion: Codable, Identifiable, Equatable, Hashable, Sendable {
    public var id: UUID
    public var text: String
    public var isAsked: Bool
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        text: String = "",
        isAsked: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.text = text
        self.isAsked = isAsked
        self.createdAt = createdAt
    }
}

/// A finished kick-counting session (count + how long it took).
/// Stored as a personal record; the app does not judge the result —
/// guidance copy points to the user's maternity team (see DESIGN.md).
public struct KickSession: Codable, Identifiable, Equatable, Hashable, Sendable {
    public var id: UUID
    public var date: Date
    public var count: Int
    public var durationSeconds: Int

    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        count: Int = 0,
        durationSeconds: Int = 0
    ) {
        self.id = id
        self.date = date
        self.count = count
        self.durationSeconds = durationSeconds
    }
}

/// A finished contraction-timing session, summarised as count plus
/// average duration/interval in seconds.
public struct ContractionSession: Codable, Identifiable, Equatable, Hashable, Sendable {
    public var id: UUID
    public var date: Date
    public var count: Int
    public var averageDurationSeconds: Int
    public var averageIntervalSeconds: Int

    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        count: Int = 0,
        averageDurationSeconds: Int = 0,
        averageIntervalSeconds: Int = 0
    ) {
        self.id = id
        self.date = date
        self.count = count
        self.averageDurationSeconds = averageDurationSeconds
        self.averageIntervalSeconds = averageIntervalSeconds
    }
}
