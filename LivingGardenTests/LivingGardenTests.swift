import XCTest
@testable import LivingGarden

// Unit tests for WeekEngine, WeekContent and GardenStore.
// Date tests pin explicit calendars/timezones so they pass on any
// machine, in any timezone, across DST changes.

final class WeekEngineTests: XCTestCase {

    private func calendar(_ timeZoneID: String) -> Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: timeZoneID)!
        return cal
    }

    private func date(_ cal: Calendar, _ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        cal.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    // MARK: Due date from LMP

    func testDueDateFromLMPAdds280Days() {
        let cal = calendar("Europe/London")
        let lmp = date(cal, 2026, 1, 1)
        let due = WeekEngine.dueDate(fromLMP: lmp, calendar: cal)
        XCTAssertEqual(WeekEngine.dayDifference(from: lmp, to: due, calendar: cal), 280)
        // 2026-01-01 + 280 days = 2026-10-08.
        XCTAssertEqual(cal.dateComponents([.year, .month, .day], from: due),
                       DateComponents(year: 2026, month: 10, day: 8))
    }

    func testDueDateFromLMPIgnoresTimeOfDay() {
        let cal = calendar("Asia/Karachi")
        let morning = WeekEngine.dueDate(fromLMP: date(cal, 2026, 3, 5, hour: 1), calendar: cal)
        let night = WeekEngine.dueDate(fromLMP: date(cal, 2026, 3, 5, hour: 23), calendar: cal)
        XCTAssertEqual(morning, night)
    }

    // MARK: Due date from scan

    func testDueDateFromScan() {
        let cal = calendar("Europe/London")
        // Scan on 2026-03-01 measuring 12w0d: 280 - 84 = 196 days later.
        let scan = date(cal, 2026, 3, 1)
        let due = WeekEngine.dueDate(scanDate: scan, weeks: 12, days: 0, calendar: cal)
        XCTAssertEqual(WeekEngine.dayDifference(from: scan, to: due, calendar: cal), 196)
        // And on the scan day the gestational age reads back as 12w0d.
        let age = WeekEngine.gestationalAge(dueDate: due, on: scan, calendar: cal)
        XCTAssertEqual(age.weeks, 12)
        XCTAssertEqual(age.days, 0)
    }

    func testDueDateFromScanWithDaysAndClamping() {
        let cal = calendar("UTC")
        let scan = date(cal, 2026, 6, 15)
        let due = WeekEngine.dueDate(scanDate: scan, weeks: 20, days: 3, calendar: cal)
        let age = WeekEngine.gestationalAge(dueDate: due, on: scan, calendar: cal)
        XCTAssertEqual(age.weeks, 20)
        XCTAssertEqual(age.days, 3)
        // Nonsense inputs clamp instead of producing nonsense dates.
        let clamped = WeekEngine.dueDate(scanDate: scan, weeks: 99, days: 99, calendar: cal)
        XCTAssertLessThanOrEqual(WeekEngine.dayDifference(from: scan, to: clamped, calendar: cal), 0)
    }

    // MARK: Gestational age boundaries

    func testGestationalAgeOnDueDateIs40Weeks() {
        let cal = calendar("Europe/London")
        let due = date(cal, 2026, 10, 8)
        let age = WeekEngine.gestationalAge(dueDate: due, on: due, calendar: cal)
        XCTAssertEqual(age.weeks, 40)
        XCTAssertEqual(age.days, 0)
        XCTAssertEqual(age.totalDays, 280)
    }

    func testGestationalAgeWeekBoundaries() {
        let cal = calendar("Europe/London")
        let due = date(cal, 2026, 10, 8)
        // 7 days before due date = 39w0d; 6 days before = 39w1d.
        let minus7 = cal.date(byAdding: .day, value: -7, to: due)!
        let minus6 = cal.date(byAdding: .day, value: -6, to: due)!
        XCTAssertEqual(WeekEngine.gestationalAge(dueDate: due, on: minus7, calendar: cal).weeks, 39)
        XCTAssertEqual(WeekEngine.gestationalAge(dueDate: due, on: minus7, calendar: cal).days, 0)
        XCTAssertEqual(WeekEngine.gestationalAge(dueDate: due, on: minus6, calendar: cal).weeks, 39)
        XCTAssertEqual(WeekEngine.gestationalAge(dueDate: due, on: minus6, calendar: cal).days, 1)
        // LMP day itself = 0w0d.
        let lmp = cal.date(byAdding: .day, value: -280, to: due)!
        XCTAssertEqual(WeekEngine.gestationalAge(dueDate: due, on: lmp, calendar: cal).totalDays, 0)
    }

    func testGestationalAgeClampsAtBothEnds() {
        let cal = calendar("UTC")
        let due = date(cal, 2026, 10, 8)
        let wayBefore = cal.date(byAdding: .day, value: -400, to: due)!
        XCTAssertEqual(WeekEngine.gestationalAge(dueDate: due, on: wayBefore, calendar: cal).totalDays, 0)
        let wayAfter = cal.date(byAdding: .day, value: 60, to: due)!
        let overdue = WeekEngine.gestationalAge(dueDate: due, on: wayAfter, calendar: cal)
        XCTAssertEqual(overdue.totalDays, 294)
        XCTAssertEqual(overdue.weeks, 42)
        XCTAssertEqual(overdue.days, 0)
    }

    // MARK: Timezone / DST safety

    func testDayMathAcrossDSTSpringForward() {
        // US DST 2026: clocks jump forward on 2026-03-08 in New York,
        // making that a 23-hour day. Calendar-day math must not drift.
        let cal = calendar("America/New_York")
        let lmp = date(cal, 2026, 2, 20)
        let due = WeekEngine.dueDate(fromLMP: lmp, calendar: cal)
        XCTAssertEqual(WeekEngine.dayDifference(from: lmp, to: due, calendar: cal), 280)
        // The day after the spring-forward is still exactly +1 week day.
        let before = date(cal, 2026, 3, 7)
        let after = date(cal, 2026, 3, 9)
        XCTAssertEqual(WeekEngine.dayDifference(from: before, to: after, calendar: cal), 2)
    }

    func testSameDueDateReadsSameWeekInDifferentTimezones() {
        // A due date stored at start-of-day in Karachi, read in London
        // on the equivalent calendar day, gives the same week.
        let karachi = calendar("Asia/Karachi")
        let london = calendar("Europe/London")
        let due = WeekEngine.dueDate(fromLMP: date(karachi, 2026, 1, 1), calendar: karachi)
        let onKarachi = date(karachi, 2026, 6, 1)
        let onLondon = date(london, 2026, 6, 1)
        let a = WeekEngine.gestationalAge(dueDate: due, on: onKarachi, calendar: karachi)
        let b = WeekEngine.gestationalAge(dueDate: due, on: onLondon, calendar: london)
        XCTAssertEqual(a.totalDays, b.totalDays)
    }

    // MARK: Trimester + days remaining

    func testTrimesterBoundaries() {
        // NHS sections: weeks 4–12 / 13–27 / 28+.
        XCTAssertEqual(WeekEngine.trimester(weeks: 4), 1)
        XCTAssertEqual(WeekEngine.trimester(weeks: 12), 1)
        XCTAssertEqual(WeekEngine.trimester(weeks: 13), 2)
        XCTAssertEqual(WeekEngine.trimester(weeks: 27), 2)
        XCTAssertEqual(WeekEngine.trimester(weeks: 28), 3)
        XCTAssertEqual(WeekEngine.trimester(weeks: 40), 3)
    }

    func testDaysRemaining() {
        let cal = calendar("Europe/London")
        let due = date(cal, 2026, 10, 8)
        XCTAssertEqual(WeekEngine.daysRemaining(dueDate: due, on: date(cal, 2026, 10, 1), calendar: cal), 7)
        XCTAssertEqual(WeekEngine.daysRemaining(dueDate: due, on: due, calendar: cal), 0)
        // Past the due date it stays 0, never negative.
        XCTAssertEqual(WeekEngine.daysRemaining(dueDate: due, on: date(cal, 2026, 10, 20), calendar: cal), 0)
    }
}

final class WeekContentTests: XCTestCase {

    func testCoversWeeks4Through40Contiguously() {
        XCTAssertEqual(WeekContent.all.count, 37)
        XCTAssertEqual(WeekContent.all.map(\.week), Array(4...40))
    }

    func testEveryEntryHasSourceAndReviewDate() {
        for info in WeekContent.all {
            XCTAssertFalse(info.sizeComparison.isEmpty, "week \(info.week) size")
            XCTAssertFalse(info.babyDevelopment.isEmpty, "week \(info.week) development")
            XCTAssertFalse(info.motherChanges.isEmpty, "week \(info.week) mother")
            XCTAssertFalse(info.tip.isEmpty, "week \(info.week) tip")
            XCTAssertTrue(
                info.sourceName.contains("NHS") || info.sourceName.contains("ACOG"),
                "week \(info.week) source must be NHS/ACOG, got \(info.sourceName)"
            )
            XCTAssertTrue(info.sourceURL.hasPrefix("https://"), "week \(info.week) source URL")
            XCTAssertFalse(info.reviewDate.isEmpty, "week \(info.week) review date")
        }
    }

    func testInfoClampsOutOfRangeWeeks() {
        XCTAssertEqual(WeekContent.info(week: 0).week, 4)
        XCTAssertEqual(WeekContent.info(week: 3).week, 4)
        XCTAssertEqual(WeekContent.info(week: 24).week, 24)
        XCTAssertEqual(WeekContent.info(week: 41).week, 40)
        XCTAssertEqual(WeekContent.info(week: 99).week, 40)
    }

    func testNoReassuranceOrDiagnosisLanguage() {
        // Editorial guardrail: content must never reassure or diagnose.
        let banned = ["nothing to worry", "no need to worry", "you have ", "diagnos"]
        for info in WeekContent.all {
            let text = (info.babyDevelopment + " " + info.motherChanges + " " + info.tip).lowercased()
            for phrase in banned {
                XCTAssertFalse(text.contains(phrase), "week \(info.week) contains '\(phrase)'")
            }
        }
    }
}

@MainActor
final class GardenStoreTests: XCTestCase {

    private var tempFile: URL!

    override func setUp() {
        super.setUp()
        tempFile = FileManager.default.temporaryDirectory
            .appendingPathComponent("LivingGardenTests-\(UUID().uuidString)", isDirectory: true)
            .appendingPathComponent("garden.json")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempFile.deletingLastPathComponent())
        super.tearDown()
    }

    func testEmptyStartByDefault() {
        let store = GardenStore(fileURL: tempFile)
        XCTAssertNil(store.profile)
        XCTAssertTrue(store.logs.isEmpty)
        XCTAssertTrue(store.appointments.isEmpty)
        XCTAssertTrue(store.questions.isEmpty)
        XCTAssertTrue(store.kickSessions.isEmpty)
        XCTAssertTrue(store.contractionSessions.isEmpty)
        XCTAssertFalse(store.isPaused)
        XCTAssertEqual(store.themeRaw, "auto")
        XCTAssertFalse(store.faceIDEnabled)
        XCTAssertTrue(store.discreetNotifications)
        XCTAssertFalse(store.isSampleData)
    }

    func testPersistenceRoundTrip() {
        let store = GardenStore(fileURL: tempFile)
        let due = Date(timeIntervalSince1970: 1_800_000_000)
        store.profile = PregnancyProfile(dueDate: due, datingMethod: .scan, scanWeeks: 12, scanDays: 2, displayName: "Test")
        store.logs = [LogEntry(symptoms: ["Tiredness"], weightKg: 65.0, mood: 4, note: "ok")]
        store.questions = [DoctorQuestion(text: "When is the next scan?")]
        store.themeRaw = "dark"

        let reloaded = GardenStore(fileURL: tempFile)
        XCTAssertEqual(reloaded.profile?.dueDate, due)
        XCTAssertEqual(reloaded.profile?.datingMethod, .scan)
        XCTAssertEqual(reloaded.profile?.scanWeeks, 12)
        XCTAssertEqual(reloaded.logs.count, 1)
        XCTAssertEqual(reloaded.logs.first?.note, "ok")
        XCTAssertEqual(reloaded.questions.first?.text, "When is the next scan?")
        XCTAssertEqual(reloaded.themeRaw, "dark")
    }

    func testPausePostsNotificationAndPersists() {
        let store = GardenStore(fileURL: tempFile)
        let expectation = XCTNSNotificationExpectation(name: .gardenPauseTracking)
        store.pauseTracking()
        wait(for: [expectation], timeout: 2)
        XCTAssertTrue(store.isPaused)
        XCTAssertTrue(GardenStore(fileURL: tempFile).isPaused)

        store.resumeTracking()
        XCTAssertFalse(store.isPaused)
        XCTAssertFalse(GardenStore(fileURL: tempFile).isPaused)
    }

    func testDeleteAllErasesEverything() {
        let store = GardenStore(fileURL: tempFile)
        store.loadSampleData()
        XCTAssertNotNil(store.profile)
        store.deleteAll()
        XCTAssertNil(store.profile)
        XCTAssertTrue(store.logs.isEmpty)
        XCTAssertFalse(store.isSampleData)
        XCTAssertFalse(FileManager.default.fileExists(atPath: tempFile.path))
        // A fresh store on the same file starts empty again.
        XCTAssertNil(GardenStore(fileURL: tempFile).profile)
    }

    func testSampleDataIsFlaggedAndAroundWeek24() {
        let store = GardenStore(fileURL: tempFile)
        let now = Date()
        store.loadSampleData(now: now)
        XCTAssertTrue(store.isSampleData)
        let profile = try! XCTUnwrap(store.profile)
        XCTAssertEqual(profile.displayName, "Sample")
        let age = WeekEngine.gestationalAge(dueDate: profile.dueDate, on: now)
        XCTAssertEqual(age.weeks, 24)
        XCTAssertEqual(age.days, 3)
        XCTAssertFalse(store.logs.isEmpty)
        XCTAssertTrue(store.logs.allSatisfy { $0.note.contains("Sample") })
    }
}
