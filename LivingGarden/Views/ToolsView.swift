import SwiftUI

/// Tools: movement (kick) counter, contraction timer, appointments,
/// doctor questions, and warning signs. Safety tools are never paywalled
/// and never reassure — they record, and they point to the care team.
struct ToolsView: View {
    @EnvironmentObject private var store: GardenStore
    #if DEBUG
    @State private var debugPush: String? = UserDefaults.standard.string(forKey: "debugScreen")
    #endif

    private var nextAppointment: Appointment? {
        store.appointments
            .filter { $0.date >= Date() }
            .sorted { $0.date < $1.date }
            .first
    }

    private var unaskedCount: Int {
        store.questions.filter { !$0.isAsked }.count
    }

    var body: some View {
        Group {
            ZStack {
                VerdantBackdrop()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VerdantHeader(
                            title: "Garden tools",
                            subtitle: "Count movements, time contractions, and keep visits and questions together.",
                            symbol: "wrench.and.screwdriver.fill"
                        )

                        if store.isPaused {
                            VerdantPausedBanner()
                        }

                        // Equal, centred tool cards, two per row.
                        LazyVGrid(
                            columns: [GridItem(.flexible(), spacing: 14),
                                      GridItem(.flexible(), spacing: 14)],
                            spacing: 14
                        ) {
                            NavigationLink {
                                KickCounterView()
                            } label: {
                                toolCard(
                                    symbol: "hand.tap.fill",
                                    title: "Movement counter",
                                    detail: lastKickText
                                )
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                ContractionTimerView()
                            } label: {
                                toolCard(
                                    symbol: "timer",
                                    title: "Contraction timer",
                                    detail: lastContractionText
                                )
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                AppointmentsView()
                            } label: {
                                toolCard(
                                    symbol: "calendar",
                                    title: "Appointments",
                                    detail: nextAppointmentText
                                )
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                AppointmentsView(focusQuestions: true)
                            } label: {
                                toolCard(
                                    symbol: "questionmark.bubble.fill",
                                    title: "Doctor questions",
                                    detail: unaskedCount == 0
                                        ? "Nothing waiting to ask"
                                        : "\(unaskedCount) waiting to ask"
                                )
                            }
                            .buttonStyle(.plain)
                        }

                        NavigationLink {
                            SafetyView()
                        } label: {
                            HStack(spacing: 14) {
                                ZStack {
                                    Circle()
                                        .fill(Color.red.opacity(0.15))
                                        .frame(width: 52, height: 52)
                                    Image(systemName: "cross.case.fill")
                                        .foregroundStyle(.red)
                                }
                                .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Warning signs — when to call now")
                                        .font(.headline)
                                        .foregroundStyle(GardenColor.ink)
                                        .multilineTextAlignment(.leading)
                                    Text("Bleeding, fluid loss, reduced movements, severe pain, and more.")
                                        .font(.subheadline)
                                        .foregroundStyle(GardenColor.inkMuted)
                                        .multilineTextAlignment(.leading)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(GardenColor.moss)
                                    .accessibilityHidden(true)
                            }
                            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .gardenCard()
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .stroke(Color.red.opacity(0.35), lineWidth: 1.5)
                        )
                        .accessibilityLabel("Warning signs. When to call your doctor, midwife, or maternity unit now.")

                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "leaf.fill")
                                .foregroundStyle(GardenColor.moss)
                                .accessibilityHidden(true)
                            Text("These tools keep records for you and your care team. They cannot check your baby's wellbeing, and a finished count or timer is never a reason to delay calling if you are worried.")
                                .font(.subheadline)
                                .foregroundStyle(GardenColor.inkMuted)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                        }
                        .gardenCard()
                        .accessibilityElement(children: .combine)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                }
            }
            .navigationTitle("Tools")
            .navigationBarTitleDisplayMode(.inline)
        #if DEBUG
        .navigationDestination(isPresented: Binding(get: { debugPush == "kick" }, set: { if !$0 { debugPush = nil } })) { KickCounterView() }
        .navigationDestination(isPresented: Binding(get: { debugPush == "contraction" }, set: { if !$0 { debugPush = nil } })) { ContractionTimerView() }
        .navigationDestination(isPresented: Binding(get: { debugPush == "appointments" }, set: { if !$0 { debugPush = nil } })) { AppointmentsView() }
        .navigationDestination(isPresented: Binding(get: { debugPush == "questions" }, set: { if !$0 { debugPush = nil } })) { AppointmentsView(focusQuestions: true) }
        .navigationDestination(isPresented: Binding(get: { debugPush == "warnings" }, set: { if !$0 { debugPush = nil } })) { SafetyView() }
        #endif
        }
    }

    private var lastKickText: String {
        guard let last = store.kickSessions.sorted(by: { $0.date > $1.date }).first else {
            return "Count 10 movements"
        }
        return "Last: \(last.count) in \(verdantDurationText(last.durationSeconds))"
    }

    private var lastContractionText: String {
        guard let last = store.contractionSessions.sorted(by: { $0.date > $1.date }).first else {
            return "Time length and gaps"
        }
        return "Last: \(last.count) contractions"
    }

    private var nextAppointmentText: String {
        guard let nextAppointment else {
            return "Add your next visit"
        }
        return "Next: \(nextAppointment.date.formatted(date: .abbreviated, time: .shortened))"
    }

    private func toolCard(symbol: String, title: String, detail: String) -> some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(LinearGradient(
                        colors: [GardenColor.moss, GardenColor.ink],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing))
                    .frame(width: 64, height: 64)
                Image(systemName: symbol)
                    .font(.title2)
                    .foregroundStyle(GardenColor.background)
            }
            .accessibilityHidden(true)
            Text(title)
                .font(.headline)
                .foregroundStyle(GardenColor.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Text(detail)
                .font(.caption)
                .foregroundStyle(GardenColor.inkMuted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 168)
        .padding(14)
        .gardenCard()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title). \(detail)")
    }
}

// MARK: - Movement (kick) counter

/// Count-to-ten movement counter with ACOG/NHS-sourced guidance.
/// Never reassures: reaching ten records a count, it does not assess
/// the baby. Reduced or changed movements mean call now — do not wait
/// for a count to finish.
private struct KickCounterView: View {
    @EnvironmentObject private var store: GardenStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion: Bool

    @State private var count: Int = 0
    @State private var startedAt: Date? = nil
    @State private var finishedDuration: Int? = nil
    @State private var justSaved: Bool = false

    private var isCounting: Bool { startedAt != nil && finishedDuration == nil }

    var body: some View {
        ZStack {
            VerdantBackdrop()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VerdantHeader(
                        title: "Movement counter",
                        subtitle: "Tap the leaf for each kick, roll, flutter, or swish you feel.",
                        symbol: "hand.tap.fill"
                    )

                    if store.isPaused {
                        VerdantPausedBanner()
                    }

                    callGuidanceCard

                    counterCard

                    guidanceCard

                    if !store.kickSessions.isEmpty {
                        GardenSectionHeader(title: "Past counts")
                        ForEach(store.kickSessions.sorted { $0.date > $1.date }.prefix(7)) { session in
                            HStack(spacing: 12) {
                                Image(systemName: "leaf.fill")
                                    .foregroundStyle(GardenColor.moss)
                                    .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(session.count) movements in \(verdantDurationText(session.durationSeconds))")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(GardenColor.ink)
                                    Text(session.date.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption)
                                        .foregroundStyle(GardenColor.inkMuted)
                                }
                                Spacer(minLength: 0)
                            }
                            .gardenCard()
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
        }
        .navigationTitle("Movement counter")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var callGuidanceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "phone.fill")
                    .foregroundStyle(.red)
                    .accessibilityHidden(true)
                Text("If movements feel reduced, weaker, or different from your baby's usual pattern, call your doctor, midwife, or maternity unit now.")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GardenColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            Text("Do not wait to finish a count, and do not wait until tomorrow. This counter is a record only — it cannot check your baby.")
                .font(.subheadline)
                .foregroundStyle(GardenColor.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .gardenCard()
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.red.opacity(0.35), lineWidth: 1.5)
        )
        .accessibilityElement(children: .combine)
    }

    private var counterCard: some View {
        VStack(spacing: 18) {
            // Ten petals fill as movements are counted.
            HStack(spacing: 6) {
                ForEach(0..<10, id: \.self) { index in
                    Image(systemName: "leaf.fill")
                        .font(.title3)
                        .foregroundStyle(index < count ? GardenColor.moss : GardenColor.moss.opacity(0.22))
                        .rotationEffect(.degrees(Double(index - 5) * 7))
                }
            }
            .accessibilityHidden(true)

            SwiftUI.TimelineView(.periodic(from: .now, by: 1)) { context in
                let elapsed = elapsedSeconds(at: context.date)
                VStack(spacing: 6) {
                    Text("\(count)")
                        .font(.system(size: 72, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(GardenColor.ink)
                    Text(elapsedText(elapsed: elapsed))
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(GardenColor.inkMuted)
                    if isCounting && elapsed >= 2 * 60 * 60 && count < 10 {
                        Text("Two hours have passed with fewer than 10 movements. Call your doctor, midwife, or maternity unit now.")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let finishedDuration {
                        Text("10 movements recorded in \(verdantDurationText(finishedDuration)). This count does not check your baby's wellbeing — if movements feel reduced or changed from the usual pattern, call your care team now.")
                            .font(.subheadline)
                            .foregroundStyle(GardenColor.inkMuted)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(count) movements counted. \(elapsedText(elapsed: elapsed))")
            }

            Button {
                tapMovement()
            } label: {
                VStack(spacing: 6) {
                    Image(systemName: "leaf.fill")
                        .font(.largeTitle)
                    Text(count == 0 && startedAt == nil ? "Tap when you feel a movement" : "I felt a movement")
                        .font(.headline)
                        .multilineTextAlignment(.center)
                }
                .frame(width: 190, height: 190)
                .foregroundStyle(GardenColor.background)
                .background(
                    Circle().fill(LinearGradient(
                        colors: [GardenColor.moss, GardenColor.ink],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing))
                )
                .overlay(Circle().stroke(GardenColor.surfaceMuted.opacity(0.6), lineWidth: 3))
                .shadow(color: GardenColor.moss.opacity(0.35), radius: 14, y: 6)
            }
            .buttonStyle(.plain)
            .disabled(finishedDuration != nil)
            .opacity(finishedDuration == nil ? 1 : 0.55)
            .sensoryFeedback(.increase, trigger: count)
            .accessibilityLabel("Count a movement. Currently \(count).")

            HStack(spacing: 12) {
                Button {
                    if count > 0 { count -= 1 }
                    if count < 10 { finishedDuration = nil }
                } label: {
                    Label("Undo", systemImage: "arrow.uturn.backward")
                }
                .buttonStyle(VerdantButtonStyle(filled: false))
                .disabled(count == 0)

                Button {
                    reset()
                } label: {
                    Label("Start over", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(VerdantButtonStyle(filled: false))
                .disabled(startedAt == nil && count == 0)
            }

            Button {
                saveSession()
            } label: {
                Label(justSaved ? "Saved" : "Finish and save count",
                      systemImage: justSaved ? "checkmark.circle.fill" : "tray.and.arrow.down.fill")
            }
            .buttonStyle(VerdantButtonStyle())
            .disabled(count == 0 || justSaved)
            .opacity(count == 0 && !justSaved ? 0.5 : 1)
            .sensoryFeedback(.success, trigger: justSaved)
        }
        .frame(maxWidth: .infinity)
        .gardenCard()
    }

    private var guidanceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            GardenSectionHeader(title: "How counting works")
            Text("ACOG describes timing how long it takes to feel 10 movements — often after your biggest meal, when movement is usually strongest. If you have not felt 10 movements within 2 hours, call your ob-gyn. The NHS adds that there is no set number that is right for every baby: a reduction or change from your baby's usual pattern is what matters, and you should contact your midwife or maternity unit immediately rather than waiting.")
                .font(.subheadline)
                .foregroundStyle(GardenColor.ink)
                .fixedSize(horizontal: false, vertical: true)
            Divider()
            VerdantSourceRow(
                name: "ACOG — The Top 6 Pregnancy Questions I Hear From First-Time Moms",
                detail: "Kick-count guidance. Last reviewed Feb 2026",
                urlString: "https://www.acog.org/womens-health/experts-and-stories/the-latest/the-top-6-pregnancy-questions-i-hear-from-first-time-moms"
            )
            Divider()
            VerdantSourceRow(
                name: "NHS — Your baby's movements in pregnancy",
                detail: "Reduced or changed movements: call immediately. Checked 31 Dec 2026",
                urlString: "https://www.abbhealthiertogether.cymru.nhs.uk/pregnant-women/worried-you-are-unwell-during-pregnancy/your-babys-movements-pregnancy"
            )
            Text("Clinician review flag: this content needs review by a qualified clinician before release.")
                .font(.caption.weight(.semibold))
                .foregroundStyle(GardenColor.inkMuted)
        }
        .gardenCard()
    }

    private func elapsedSeconds(at now: Date) -> Int {
        if let finishedDuration {
            return finishedDuration
        }
        guard let startedAt else { return 0 }
        return max(0, Int(now.timeIntervalSince(startedAt)))
    }

    private func elapsedText(elapsed: Int) -> String {
        if startedAt == nil {
            return "Not started yet"
        }
        return "Counting for \(verdantDurationText(elapsed))"
    }

    private func tapMovement() {
        if startedAt == nil {
            startedAt = Date()
        }
        count += 1
        justSaved = false
        if count >= 10, let startedAt {
            finishedDuration = max(1, Int(Date().timeIntervalSince(startedAt)))
        }
    }

    private func reset() {
        count = 0
        startedAt = nil
        finishedDuration = nil
        justSaved = false
    }

    private func saveSession() {
        guard count > 0, let startedAt else { return }
        let duration = finishedDuration ?? max(1, Int(Date().timeIntervalSince(startedAt)))
        store.kickSessions.append(KickSession(
            id: UUID(), date: startedAt, count: count, durationSeconds: duration))
        store.save()
        justSaved = true
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            reset()
        }
    }
}

// MARK: - Contraction timer

/// Times each contraction and the gap between starts. Guidance is
/// deliberately provider-led: follow your care team's timing advice,
/// and call now for the warning signs listed.
private struct ContractionTimerView: View {
    @EnvironmentObject private var store: GardenStore

    private struct TimedContraction: Identifiable {
        let id: UUID = UUID()
        let startedAt: Date
        var endedAt: Date? = nil

        var durationSeconds: Int? {
            guard let endedAt else { return nil }
            return max(1, Int(endedAt.timeIntervalSince(startedAt)))
        }
    }

    @State private var contractions: [TimedContraction] = []
    @State private var justSaved: Bool = false

    private var activeContraction: TimedContraction? {
        contractions.last(where: { $0.endedAt == nil })
    }

    private var completed: [TimedContraction] {
        contractions.filter { $0.endedAt != nil }
    }

    var body: some View {
        ZStack {
            VerdantBackdrop()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VerdantHeader(
                        title: "Contraction timer",
                        subtitle: "Tap when a contraction starts, tap again when it ends. The garden keeps the rhythm.",
                        symbol: "timer"
                    )

                    if store.isPaused {
                        VerdantPausedBanner()
                    }

                    callGuidanceCard
                    timerCard

                    if !contractions.isEmpty {
                        GardenSectionHeader(title: "This session")
                        ForEach(Array(contractions.enumerated().reversed()), id: \.element.id) { index, contraction in
                            contractionRow(index: index, contraction: contraction)
                        }
                    }

                    if !store.contractionSessions.isEmpty {
                        GardenSectionHeader(title: "Past sessions")
                        ForEach(store.contractionSessions.sorted { $0.date > $1.date }.prefix(7)) { session in
                            HStack(spacing: 12) {
                                Image(systemName: "waveform.path.ecg")
                                    .foregroundStyle(GardenColor.moss)
                                    .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(session.count) contractions · avg length \(verdantDurationText(session.averageDurationSeconds)) · avg gap \(verdantDurationText(session.averageIntervalSeconds))")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(GardenColor.ink)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text(session.date.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption)
                                        .foregroundStyle(GardenColor.inkMuted)
                                }
                                Spacer(minLength: 0)
                            }
                            .gardenCard()
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
        }
        .navigationTitle("Contraction timer")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var callGuidanceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "phone.fill")
                    .foregroundStyle(.red)
                    .accessibilityHidden(true)
                Text("Follow your care team's guidance on when to call or come in — timing rules differ by person and pregnancy.")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GardenColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            Text("Call your doctor, midwife, or maternity unit now if contractions are regular before 37 weeks, your waters break, you have bleeding, your baby moves less or differently, pain is severe or constant between contractions, or you feel unwell or feverish. This timer cannot tell whether you are in labour.")
                .font(.subheadline)
                .foregroundStyle(GardenColor.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
            NavigationLink {
                SafetyView()
            } label: {
                Label("See all warning signs", systemImage: "cross.case.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GardenColor.moss)
                    .frame(minHeight: 44)
            }
            .accessibilityLabel("See all warning signs")
        }
        .gardenCard()
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.red.opacity(0.35), lineWidth: 1.5)
        )
    }

    private var timerCard: some View {
        VStack(spacing: 18) {
            SwiftUI.TimelineView(.periodic(from: .now, by: 1)) { context in
                VStack(spacing: 6) {
                    if let activeContraction {
                        Text(verdantDurationText(max(0, Int(context.date.timeIntervalSince(activeContraction.startedAt)))))
                            .font(.system(size: 64, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(GardenColor.ink)
                        Text("Contraction \(contractions.count) in progress")
                            .font(.headline)
                            .foregroundStyle(GardenColor.inkMuted)
                    } else if let last = completed.last, let duration = last.durationSeconds {
                        Text(verdantDurationText(duration))
                            .font(.system(size: 64, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(GardenColor.ink)
                        Text("Last contraction length · \(completed.count) timed")
                            .font(.headline)
                            .foregroundStyle(GardenColor.inkMuted)
                            .multilineTextAlignment(.center)
                    } else {
                        Text("0:00")
                            .font(.system(size: 64, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(GardenColor.ink)
                        Text("Ready when you are")
                            .font(.headline)
                            .foregroundStyle(GardenColor.inkMuted)
                    }
                    if let averageText {
                        Text(averageText)
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(GardenColor.inkMuted)
                            .multilineTextAlignment(.center)
                    }
                }
                .accessibilityElement(children: .combine)
            }

            Button {
                toggleContraction()
            } label: {
                VStack(spacing: 6) {
                    Image(systemName: activeContraction == nil ? "play.fill" : "stop.fill")
                        .font(.largeTitle)
                    Text(activeContraction == nil ? "Contraction started" : "Contraction ended")
                        .font(.headline)
                        .multilineTextAlignment(.center)
                }
                .frame(width: 190, height: 190)
                .foregroundStyle(activeContraction == nil ? Color.black.opacity(0.8) : GardenColor.background)
                .background(
                    Circle().fill(LinearGradient(
                        colors: activeContraction == nil
                            ? [GardenColor.gold, GardenColor.clay]
                            : [GardenColor.moss, GardenColor.ink],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing))
                )
                .overlay(Circle().stroke(GardenColor.surfaceMuted.opacity(0.6), lineWidth: 3))
                .shadow(color: GardenColor.moss.opacity(0.35), radius: 14, y: 6)
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.impact(weight: .medium), trigger: contractions.count)
            .accessibilityLabel(activeContraction == nil
                ? "Start timing a contraction"
                : "Stop timing this contraction")

            HStack(spacing: 12) {
                Button {
                    if activeContraction == nil, !contractions.isEmpty {
                        contractions.removeLast()
                    }
                } label: {
                    Label("Undo last", systemImage: "arrow.uturn.backward")
                }
                .buttonStyle(VerdantButtonStyle(filled: false))
                .disabled(contractions.isEmpty || activeContraction != nil)

                Button {
                    contractions = []
                    justSaved = false
                } label: {
                    Label("Clear", systemImage: "trash")
                }
                .buttonStyle(VerdantButtonStyle(filled: false))
                .disabled(contractions.isEmpty)
            }

            Button {
                saveSession()
            } label: {
                Label(justSaved ? "Saved" : "Finish and save session",
                      systemImage: justSaved ? "checkmark.circle.fill" : "tray.and.arrow.down.fill")
            }
            .buttonStyle(VerdantButtonStyle())
            .disabled(completed.isEmpty || activeContraction != nil || justSaved)
            .opacity(completed.isEmpty || activeContraction != nil ? 0.5 : 1)
            .sensoryFeedback(.success, trigger: justSaved)
        }
        .frame(maxWidth: .infinity)
        .gardenCard()
    }

    private var averageText: String? {
        guard !completed.isEmpty else { return nil }
        let durations = completed.compactMap { $0.durationSeconds }
        let averageDuration = durations.reduce(0, +) / max(1, durations.count)
        let starts = contractions.map { $0.startedAt }
        var intervals: [Int] = []
        if starts.count > 1 {
            for index in 1..<starts.count {
                intervals.append(max(0, Int(starts[index].timeIntervalSince(starts[index - 1]))))
            }
        }
        if let averageInterval = intervals.isEmpty ? nil : intervals.reduce(0, +) / intervals.count {
            return "Average length \(verdantDurationText(averageDuration)) · average gap \(verdantDurationText(averageInterval))"
        }
        return "Average length \(verdantDurationText(averageDuration))"
    }

    private func contractionRow(index: Int, contraction: TimedContraction) -> some View {
        let interval: Int? = index > 0
            ? max(0, Int(contraction.startedAt.timeIntervalSince(contractions[index - 1].startedAt)))
            : nil
        return HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(GardenColor.sage.opacity(0.4))
                    .frame(width: 44, height: 44)
                Text("\(index + 1)")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(GardenColor.inkMuted)
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(contraction.durationSeconds.map { "Lasted \(verdantDurationText($0))" } ?? "In progress…")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GardenColor.ink)
                Text("Started \(contraction.startedAt.formatted(date: .omitted, time: .standard))"
                    + (interval.map { " · \($0 / 60) min \($0 % 60)s after the previous start" } ?? ""))
                    .font(.caption)
                    .foregroundStyle(GardenColor.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .gardenCard()
        .accessibilityElement(children: .combine)
    }

    private func toggleContraction() {
        justSaved = false
        if let activeIndex = contractions.lastIndex(where: { $0.endedAt == nil }) {
            contractions[activeIndex].endedAt = Date()
        } else {
            contractions.append(TimedContraction(startedAt: Date()))
        }
    }

    private func saveSession() {
        let finished = completed
        guard let first = finished.first else { return }
        let durations = finished.compactMap { $0.durationSeconds }
        let averageDuration = durations.isEmpty ? 0 : durations.reduce(0, +) / durations.count
        let starts = contractions.map { $0.startedAt }
        var intervals: [Int] = []
        if starts.count > 1 {
            for index in 1..<starts.count {
                intervals.append(max(0, Int(starts[index].timeIntervalSince(starts[index - 1]))))
            }
        }
        let averageInterval = intervals.isEmpty ? 0 : intervals.reduce(0, +) / intervals.count
        store.contractionSessions.append(ContractionSession(
            id: UUID(),
            date: first.startedAt,
            count: finished.count,
            averageDurationSeconds: averageDuration,
            averageIntervalSeconds: averageInterval
        ))
        store.save()
        justSaved = true
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            contractions = []
            justSaved = false
        }
    }
}
