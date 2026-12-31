import Combine
import Foundation

// MARK: - GardenStore
//
// The single source of truth for the app. Privacy by architecture:
// everything lives in one JSON file in Application Support on this
// device. No account, no network, no analytics. `deleteAll()` removes
// the file and every in-memory value.
//
// Persistence model: each @Published property saves on change via
// `didSet` (guarded so loading never triggers a save), and `save()`
// is also public so Views/Services can force a write after mutating
// a nested value. Saving also mirrors the due date + pause flag into
// the App Group suite so the widget can show the current week.

public extension Notification.Name {
    /// Posted by `GardenStore.pauseTracking()`. Services (e.g. the
    /// notification scheduler) observe this and cancel every pending
    /// reminder immediately — the loss/pause flow must go quiet.
    static let gardenPauseTracking = Notification.Name("gardenPauseTracking")
    /// Posted by `GardenStore.resumeTracking()`.
    static let gardenResumeTracking = Notification.Name("gardenResumeTracking")
}

@MainActor
public final class GardenStore: ObservableObject {

    // MARK: Published state (empty start by default)

    @Published public var profile: PregnancyProfile? { didSet { saveIfNeeded() } }
    @Published public var logs: [LogEntry] = [] { didSet { saveIfNeeded() } }
    @Published public var appointments: [Appointment] = [] { didSet { saveIfNeeded() } }
    @Published public var questions: [DoctorQuestion] = [] { didSet { saveIfNeeded() } }
    @Published public var kickSessions: [KickSession] = [] { didSet { saveIfNeeded() } }
    @Published public var contractionSessions: [ContractionSession] = [] { didSet { saveIfNeeded() } }

    /// True after `pauseTracking()` (e.g. pregnancy loss, or the user
    /// simply wants quiet). While paused the UI hides week updates and
    /// Services must not schedule notifications.
    @Published public var isPaused: Bool = false { didSet { saveIfNeeded() } }

    /// "auto" | "light" | "dark" — kept as a raw string so the design
    /// layer owns the enum.
    @Published public var themeRaw: String = "auto" { didSet { saveIfNeeded() } }

    /// Optional Face ID lock for opening the app (off by default).
    @Published public var faceIDEnabled: Bool = false { didSet { saveIfNeeded() } }

    /// When true, notification text never mentions pregnancy
    /// (on by default — discreet on a lock screen).
    @Published public var discreetNotifications: Bool = true { didSet { saveIfNeeded() } }

    /// True only while flagged sample data is loaded (screenshots /
    /// demo). Real user data never sets this.
    @Published public private(set) var isSampleData: Bool = false

    // MARK: Storage

    /// App Group shared with the widget. If the suite is unavailable
    /// (e.g. unsigned simulator build), mirroring silently no-ops and
    /// the widget falls back to its labelled sample entry.
    public static let appGroupSuiteName = "group.com.example.livinggarden"
    static let widgetDueDateKey = "widget.dueDate"
    static let widgetIsPausedKey = "widget.isPaused"

    private let fileURL: URL
    private var isLoading = false

    private struct Snapshot: Codable {
        var profile: PregnancyProfile?
        var logs: [LogEntry]
        var appointments: [Appointment]
        var questions: [DoctorQuestion]
        var kickSessions: [KickSession]
        var contractionSessions: [ContractionSession]
        var isPaused: Bool
        var themeRaw: String
        var faceIDEnabled: Bool
        var discreetNotifications: Bool
        var isSampleData: Bool
    }

    /// - Parameter fileURL: injectable for tests. Defaults to
    ///   `Application Support/LivingGarden/garden.json`.
    public init(fileURL: URL? = nil) {
        self.fileURL = fileURL ?? Self.defaultFileURL()
        load()
    }

    private static func defaultFileURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base
            .appendingPathComponent("LivingGarden", isDirectory: true)
            .appendingPathComponent("garden.json")
    }

    // MARK: Load / save

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data)
        else { return } // No file yet: empty start, nothing to do.

        isLoading = true
        profile = snapshot.profile
        logs = snapshot.logs
        appointments = snapshot.appointments
        questions = snapshot.questions
        kickSessions = snapshot.kickSessions
        contractionSessions = snapshot.contractionSessions
        isPaused = snapshot.isPaused
        themeRaw = snapshot.themeRaw
        faceIDEnabled = snapshot.faceIDEnabled
        discreetNotifications = snapshot.discreetNotifications
        isSampleData = snapshot.isSampleData
        isLoading = false
    }

    private func saveIfNeeded() {
        guard !isLoading else { return }
        save()
    }

    /// Writes the whole store to disk (atomically) and mirrors the
    /// widget values into the App Group suite. Safe to call often;
    /// the data set is tiny. Failures are swallowed deliberately —
    /// a failed write must never crash the journal UI — but the next
    /// change retries the full snapshot.
    public func save() {
        let snapshot = Snapshot(
            profile: profile,
            logs: logs,
            appointments: appointments,
            questions: questions,
            kickSessions: kickSessions,
            contractionSessions: contractionSessions,
            isPaused: isPaused,
            themeRaw: themeRaw,
            faceIDEnabled: faceIDEnabled,
            discreetNotifications: discreetNotifications,
            isSampleData: isSampleData
        )
        if let data = try? JSONEncoder().encode(snapshot) {
            try? FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try? data.write(to: fileURL, options: [.atomic])
        }
        mirrorToWidgetSuite()
    }

    private func mirrorToWidgetSuite() {
        guard let suite = UserDefaults(suiteName: Self.appGroupSuiteName) else { return }
        if let profile {
            suite.set(profile.dueDate.timeIntervalSince1970, forKey: Self.widgetDueDateKey)
        } else {
            suite.removeObject(forKey: Self.widgetDueDateKey)
        }
        suite.set(isPaused, forKey: Self.widgetIsPausedKey)
    }

    // MARK: Pause / resume (loss-sensitive)

    /// Stops tracking quietly: sets `isPaused`, persists, and posts
    /// `.gardenPauseTracking` so Services cancel every pending
    /// notification. Data is kept (the user may return to it);
    /// `deleteAll()` is the separate, explicit erase.
    public func pauseTracking() {
        isPaused = true // didSet persists + mirrors to widget
        NotificationCenter.default.post(name: .gardenPauseTracking, object: self)
    }

    public func resumeTracking() {
        isPaused = false
        NotificationCenter.default.post(name: .gardenResumeTracking, object: self)
    }

    // MARK: Delete everything

    /// Erases all data: in-memory state, the JSON file, and the
    /// widget mirror. Settings return to defaults. Also posts the
    /// pause notification so no reminder can fire afterwards.
    public func deleteAll() {
        isLoading = true
        profile = nil
        logs = []
        appointments = []
        questions = []
        kickSessions = []
        contractionSessions = []
        isPaused = false
        themeRaw = "auto"
        faceIDEnabled = false
        discreetNotifications = true
        isSampleData = false
        isLoading = false

        try? FileManager.default.removeItem(at: fileURL)
        if let suite = UserDefaults(suiteName: Self.appGroupSuiteName) {
            suite.removeObject(forKey: Self.widgetDueDateKey)
            suite.removeObject(forKey: Self.widgetIsPausedKey)
        }
        NotificationCenter.default.post(name: .gardenPauseTracking, object: self)
    }

    // MARK: Sample data (flagged, screenshots/demo only)

    /// Loads clearly-flagged sample data around week 24, with the due
    /// date computed from today so screenshots always show the same
    /// week. Every sample record says "Sample" in its text, and
    /// `isSampleData` stays true until `deleteAll()` or real setup.
    public func loadSampleData(now: Date = Date(), calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        // Week 24 + 3 days => 280 - 171 = 109 days until due date.
        let dueDate = calendar.date(byAdding: .day, value: 109, to: today) ?? today
        let lmp = calendar.date(byAdding: .day, value: -171, to: today) ?? today

        isLoading = true
        profile = PregnancyProfile(
            dueDate: dueDate,
            datingMethod: .lastPeriod,
            lastPeriodDate: lmp,
            displayName: "Sample"
        )
        logs = [
            LogEntry(
                date: calendar.date(byAdding: .day, value: -2, to: today) ?? today,
                symptoms: ["Tiredness"],
                weightKg: 64.5,
                mood: 4,
                note: "Sample log entry."
            ),
            LogEntry(
                date: today,
                symptoms: ["Heartburn"],
                weightKg: 64.8,
                mood: 3,
                note: "Sample log entry — felt lots of movement today."
            ),
        ]
        appointments = [
            Appointment(
                date: calendar.date(byAdding: .day, value: 9, to: today) ?? today,
                title: "Sample midwife appointment",
                location: "Sample clinic",
                notes: "Sample appointment.",
                reminderEnabled: true
            ),
        ]
        questions = [
            DoctorQuestion(text: "Sample question: what should I pack for the hospital?", isAsked: false, createdAt: today),
            DoctorQuestion(text: "Sample question: when is my next scan?", isAsked: true, createdAt: today),
        ]
        kickSessions = [
            KickSession(date: today, count: 10, durationSeconds: 24 * 60),
        ]
        contractionSessions = []
        isPaused = false
        isSampleData = true
        isLoading = false
        save()
    }
}
