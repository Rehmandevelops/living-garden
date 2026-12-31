import SwiftUI

// MARK: - Shared garden styling (used by Log / Tools / More / Appointments / Safety)

/// The living-garden world behind every screen: sky wash, soft hills,
/// drifting leaves and fireflies. Purely decorative and hidden from
/// VoiceOver; honours Reduce Motion by standing still.
struct VerdantBackdrop: View {
    @Environment(\.colorScheme) private var colorScheme: ColorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion: Bool
    @State private var drift: Bool = false

    var body: some View {
        // GeometryReader pins the backdrop to the proposed (screen) size.
        // Without it the 560pt hills set the ZStack's ideal width, so every
        // screen using this backdrop laid out wider than the phone and its
        // content was centred and clipped on both sides.
        GeometryReader { geometry in
        ZStack {
            LinearGradient(
                colors: colorScheme == .dark
                    ? [GardenColor.background, GardenColor.surface, GardenColor.moss.opacity(0.45)]
                    : [GardenColor.sage.opacity(0.50), GardenColor.background, GardenColor.sage.opacity(0.35)],
                startPoint: .top,
                endPoint: .bottom
            )
            // Sun / moon glow
            Circle()
                .fill(GardenColor.gold.opacity(colorScheme == .dark ? 0.35 : 0.55))
                .frame(width: 150, height: 150)
                .blur(radius: 40)
                .offset(x: 130, y: -320)
            // Hills
            Ellipse()
                .fill(GardenColor.moss.opacity(colorScheme == .dark ? 0.35 : 0.30))
                .frame(width: 560, height: 240)
                .offset(x: -150, y: 430)
            Ellipse()
                .fill(GardenColor.sage.opacity(colorScheme == .dark ? 0.25 : 0.35))
                .frame(width: 520, height: 220)
                .offset(x: 170, y: 470)
            // Leaves
            ForEach(0..<7, id: \.self) { index in
                Image(systemName: "leaf.fill")
                    .font(.system(size: CGFloat(13 + index * 3)))
                    .foregroundStyle(index % 2 == 0 ? GardenColor.sage : GardenColor.blossom)
                    .opacity(0.45)
                    .rotationEffect(.degrees(drift ? Double(index * 24) : Double(index * -18)))
                    .offset(
                        x: CGFloat(-160 + index * 52),
                        y: CGFloat(-300 + (index % 3) * 190) + (drift ? 14 : -14)
                    )
            }
            // Fireflies / pollen
            ForEach(0..<10, id: \.self) { index in
                Circle()
                    .fill(GardenColor.gold.opacity(0.65))
                    .frame(width: 4, height: 4)
                    .offset(
                        x: CGFloat(-170 + (index * 37) % 340),
                        y: CGFloat(-260 + (index * 83) % 520)
                    )
                    .opacity(drift ? 0.35 : 0.9)
            }
        }
        .frame(width: geometry.size.width, height: geometry.size.height)
        .clipped()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 7).repeatForever(autoreverses: true)) {
                drift = true
            }
        }
    }
}

/// Screen header with a garden badge, used at the top of every screen
/// so no screen reads as a plain list.
struct VerdantHeader: View {
    let title: String
    let subtitle: String
    let symbol: String

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            ZStack {
                Circle()
                    .fill(LinearGradient(
                        colors: [GardenColor.moss, GardenColor.ink],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing))
                    .frame(width: 56, height: 56)
                Image(systemName: symbol)
                    .font(.title2)
                    .foregroundStyle(GardenColor.background)
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.title2.bold())
                    .foregroundStyle(GardenColor.ink)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(GardenColor.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Full-width garden button, minimum 52pt tall, centred label.
struct VerdantButtonStyle: ButtonStyle {
    var filled: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(filled ? GardenColor.surface : GardenColor.inkMuted)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(filled
                        ? AnyShapeStyle(LinearGradient(
                            colors: [GardenColor.moss, GardenColor.ink],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing))
                        : AnyShapeStyle(GardenColor.surfaceMuted.opacity(0.75)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(GardenColor.moss.opacity(filled ? 0 : 0.5), lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.75 : 1)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
    }
}

/// Gentle banner shown while tracking is paused (including after a loss).
struct VerdantPausedBanner: View {
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "moon.zzz.fill")
                .foregroundStyle(GardenColor.inkMuted)
                .accessibilityHidden(true)
            Text("Tracking is paused. The garden is resting — no updates or reminders will be sent. You can resume or delete everything in More, whenever you are ready.")
                .font(.subheadline)
                .foregroundStyle(GardenColor.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .gardenCard()
        .accessibilityElement(children: .combine)
    }
}

/// Tappable source link with its review/check date, so every medical
/// statement in the app can be traced.
struct VerdantSourceRow: View {
    let name: String
    let detail: String
    let urlString: String

    var body: some View {
        if let url = URL(string: urlString) {
            Link(destination: url) {
                HStack(spacing: 12) {
                    Image(systemName: "book.closed.fill")
                        .foregroundStyle(GardenColor.moss)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(GardenColor.ink)
                            .multilineTextAlignment(.leading)
                        Text(detail)
                            .font(.caption)
                            .foregroundStyle(GardenColor.inkMuted)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "arrow.up.right.square")
                        .foregroundStyle(GardenColor.moss)
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .accessibilityLabel("\(name). \(detail). Opens in browser.")
        }
    }
}

/// Week number derived from the due date (280-day pregnancy), clamped
/// to the range the app displays. Display only — dating is set by the
/// care team.
func verdantCurrentWeek(dueDate: Date) -> Int {
    let calendar = Calendar.current
    let daysRemaining = calendar.dateComponents(
        [.day],
        from: calendar.startOfDay(for: Date()),
        to: calendar.startOfDay(for: dueDate)
    ).day ?? 0
    let gestationalDays = 280 - daysRemaining
    return min(42, max(1, gestationalDays / 7 + 1))
}

func verdantDurationText(_ seconds: Int) -> String {
    let safe = max(0, seconds)
    let hours = safe / 3600
    let minutes = (safe % 3600) / 60
    let remainder = safe % 60
    if hours > 0 {
        return String(format: "%d:%02d:%02d", hours, minutes, remainder)
    }
    return String(format: "%d:%02d", minutes, remainder)
}

// MARK: - Log

/// Daily log: symptoms, mood, weight and a note in at most three taps
/// (open tab → tap a symptom or mood → Save). Equal, centred controls;
/// the weight slider lives in a fixed-height row so nothing jumps.
struct LogView: View {
    @EnvironmentObject private var store: GardenStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion: Bool

    @State private var selectedSymptoms: Set<String> = []
    @State private var mood: Int = 0 // 0 = not chosen, 1...5 chosen
    @State private var includeWeight: Bool = false
    @State private var weightKg: Double = 65.0
    @State private var note: String = ""
    @State private var editingID: UUID? = nil
    @State private var justSaved: Bool = false
    @State private var logToDelete: LogEntry? = nil
    @FocusState private var noteFocused: Bool

    private let symptomOptions: [String] = [
        "Nausea", "Fatigue", "Back pain",
        "Heartburn", "Swelling", "Headache",
        "Cramps", "Poor sleep", "Appetite change",
        "Sore breasts", "Mood swings", "Feeling well"
    ]

    private let moodOptions: [(value: Int, label: String, symbol: String)] = [
        (1, "Low", "cloud.rain.fill"),
        (2, "A little low", "cloud.fill"),
        (3, "Steady", "leaf.fill"),
        (4, "Good", "sun.min.fill"),
        (5, "Bright", "sun.max.fill")
    ]

    private var canSave: Bool {
        !selectedSymptoms.isEmpty || mood > 0 || includeWeight
            || !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var sortedLogs: [LogEntry] {
        store.logs.sorted { $0.date > $1.date }
    }

    var body: some View {
            ZStack {
                VerdantBackdrop()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VerdantHeader(
                            title: "Today in the garden",
                            subtitle: "A quick note of how today feels. One tap on a symptom, one on Save — done.",
                            symbol: "leaf.fill"
                        )

                        if store.isPaused {
                            VerdantPausedBanner()
                        }

                        quickLogCard

                        if selectedSymptoms.contains("Headache") || selectedSymptoms.contains("Swelling") {
                            warningHintCard
                        }

                        weightTrendCard

                        GardenSectionHeader(title: "Your log history")
                        if sortedLogs.isEmpty {
                            emptyState
                        } else {
                            ForEach(sortedLogs) { log in
                                historyCard(log)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                }
            }
            .navigationTitle("Log")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        SafetyView()
                    } label: {
                        Label("Warning signs", systemImage: "cross.case.fill")
                    }
                    .accessibilityLabel("Warning signs — when to call your doctor or midwife")
                }
            }
            .confirmationDialog(
                "Delete this log entry?",
                isPresented: Binding(
                    get: { logToDelete != nil },
                    set: { if !$0 { logToDelete = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Delete entry", role: .destructive) {
                    if let logToDelete {
                        store.logs.removeAll { $0.id == logToDelete.id }
                        store.save()
                    }
                    logToDelete = nil
                }
                Button("Keep it", role: .cancel) { logToDelete = nil }
            }
    }

    // MARK: Quick log

    private var quickLogCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            GardenSectionHeader(title: editingID == nil ? "How does today feel?" : "Editing your entry")

            // Symptoms: equal-width, centred chips, three per row.
            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 10),
                          GridItem(.flexible(), spacing: 10),
                          GridItem(.flexible(), spacing: 10)],
                spacing: 10
            ) {
                ForEach(symptomOptions, id: \.self) { symptom in
                    let isSelected = selectedSymptoms.contains(symptom)
                    Button {
                        if isSelected {
                            selectedSymptoms.remove(symptom)
                        } else {
                            selectedSymptoms.insert(symptom)
                        }
                    } label: {
                        Text(symptom)
                            .font(.subheadline.weight(isSelected ? .semibold : .regular))
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .padding(.horizontal, 4)
                            .foregroundStyle(isSelected ? GardenColor.surface : GardenColor.ink)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(isSelected ? GardenColor.moss : GardenColor.surfaceMuted.opacity(0.8))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(GardenColor.moss.opacity(isSelected ? 0 : 0.45), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(symptom)
                    .accessibilityAddTraits(isSelected ? [.isSelected] : [])
                }
            }

            // Mood: five equal, centred choices.
            VStack(alignment: .leading, spacing: 8) {
                Text("Mood")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GardenColor.inkMuted)
                HStack(spacing: 8) {
                    ForEach(moodOptions, id: \.value) { option in
                        let isSelected = mood == option.value
                        Button {
                            mood = isSelected ? 0 : option.value
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: option.symbol)
                                    .font(.title3)
                                Text(option.label)
                                    .font(.caption2)
                                    .multilineTextAlignment(.center)
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.8)
                            }
                            .frame(maxWidth: .infinity, minHeight: 64)
                            .foregroundStyle(isSelected ? GardenColor.surface : GardenColor.inkMuted)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(isSelected ? GardenColor.gold : GardenColor.surfaceMuted.opacity(0.8))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(GardenColor.gold.opacity(isSelected ? 0 : 0.5), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Mood \(option.label)")
                        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
                    }
                }
            }

            // Weight: fixed-height row, fixed-width value — slider never shifts.
            VStack(alignment: .leading, spacing: 8) {
                Toggle(isOn: $includeWeight.animation(reduceMotion ? nil : .easeInOut(duration: 0.2))) {
                    Text("Record weight")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(GardenColor.inkMuted)
                }
                .tint(GardenColor.moss)
                .frame(minHeight: 44)

                HStack(spacing: 12) {
                    Image(systemName: "scalemass.fill")
                        .foregroundStyle(GardenColor.moss)
                        .accessibilityHidden(true)
                    Slider(value: $weightKg, in: 35...150, step: 0.1)
                        .tint(GardenColor.moss)
                        .disabled(!includeWeight)
                        .accessibilityLabel("Weight in kilograms")
                        .accessibilityValue(String(format: "%.1f kilograms", weightKg))
                    Text(String(format: "%.1f kg", weightKg))
                        .font(.body.weight(.semibold).monospacedDigit())
                        .foregroundStyle(GardenColor.ink)
                        .frame(width: 86, alignment: .trailing)
                }
                .frame(height: 44)
                .opacity(includeWeight ? 1 : 0.4)
            }

            // Note
            VStack(alignment: .leading, spacing: 8) {
                Text("Note (optional)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GardenColor.inkMuted)
                TextField("Anything you want to remember about today…", text: $note, axis: .vertical)
                    .lineLimit(3...6)
                    .focused($noteFocused)
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(GardenColor.surfaceMuted.opacity(0.85))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(GardenColor.moss.opacity(0.35), lineWidth: 1)
                    )
                    .accessibilityLabel("Note")
            }

            Button {
                saveEntry()
            } label: {
                Label(
                    justSaved ? "Saved to your garden" : (editingID == nil ? "Save today's log" : "Save changes"),
                    systemImage: justSaved ? "checkmark.circle.fill" : "leaf.fill"
                )
            }
            .buttonStyle(VerdantButtonStyle())
            .disabled(!canSave && !justSaved)
            .opacity(canSave || justSaved ? 1 : 0.5)
            .sensoryFeedback(.success, trigger: justSaved)

            if editingID != nil {
                Button("Cancel editing") {
                    resetForm()
                }
                .buttonStyle(VerdantButtonStyle(filled: false))
            }
        }
        .gardenCard()
    }

    private var warningHintCard: some View {
        NavigationLink {
            SafetyView()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(GardenColor.gold)
                    .accessibilityHidden(true)
                Text("A headache that will not ease, or sudden swelling of your face or hands, can be a warning sign. Tap to see when to call your doctor or midwife now.")
                    .font(.subheadline)
                    .foregroundStyle(GardenColor.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .foregroundStyle(GardenColor.moss)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .gardenCard()
        .accessibilityLabel("Warning signs. A headache that will not ease, or sudden swelling, can be a warning sign. Opens the warning signs screen.")
    }

    // MARK: Weight trend (vine)

    @ViewBuilder
    private var weightTrendCard: some View {
        let points = store.logs
            .filter { $0.weightKg != nil }
            .sorted { $0.date < $1.date }
            .suffix(14)
        if points.count >= 2 {
            VStack(alignment: .leading, spacing: 10) {
                GardenSectionHeader(title: "Your weight vine")
                GeometryReader { geometry in
                    let weights = points.compactMap { $0.weightKg }
                    let low = (weights.min() ?? 0) - 1
                    let high = (weights.max() ?? 1) + 1
                    let span = max(0.1, high - low)
                    ZStack {
                        Path { path in
                            for (index, weight) in weights.enumerated() {
                                let x = weights.count == 1
                                    ? geometry.size.width / 2
                                    : geometry.size.width * CGFloat(index) / CGFloat(weights.count - 1)
                                let y = geometry.size.height
                                    - geometry.size.height * CGFloat((weight - low) / span)
                                if index == 0 {
                                    path.move(to: CGPoint(x: x, y: y))
                                } else {
                                    path.addLine(to: CGPoint(x: x, y: y))
                                }
                            }
                        }
                        .stroke(GardenColor.moss, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                        ForEach(Array(weights.enumerated()), id: \.offset) { index, weight in
                            let x = weights.count == 1
                                ? geometry.size.width / 2
                                : geometry.size.width * CGFloat(index) / CGFloat(weights.count - 1)
                            let y = geometry.size.height
                                - geometry.size.height * CGFloat((weight - low) / span)
                            Image(systemName: "leaf.fill")
                                .font(.caption2)
                                .foregroundStyle(GardenColor.sage)
                                .position(x: x, y: y)
                        }
                    }
                }
                .frame(height: 90)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(weightTrendAccessibilityLabel(points: Array(points)))
                Text("Your own record over time. This app does not judge weight changes — bring any questions to your care team.")
                    .font(.caption)
                    .foregroundStyle(GardenColor.inkMuted)
            }
            .gardenCard()
        }
    }

    private func weightTrendAccessibilityLabel(points: [LogEntry]) -> String {
        guard let first = points.first?.weightKg, let last = points.last?.weightKg else {
            return "Weight trend"
        }
        return String(
            format: "Weight trend from %.1f kilograms to %.1f kilograms across %d entries",
            first, last, points.count)
    }

    // MARK: History

    private var emptyState: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(GardenColor.sage.opacity(0.35))
                    .frame(width: 84, height: 84)
                Image(systemName: "sprout.fill")
                    .font(.largeTitle)
                    .foregroundStyle(GardenColor.inkMuted)
            }
            .accessibilityHidden(true)
            Text("Nothing planted yet")
                .font(.headline)
                .foregroundStyle(GardenColor.ink)
            Text("Your first log will grow here. Tap a symptom above, then Save — that is all it takes.")
                .font(.subheadline)
                .foregroundStyle(GardenColor.inkMuted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .gardenCard()
        .accessibilityElement(children: .combine)
    }

    private func historyCard(_ log: LogEntry) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "leaf.fill")
                    .foregroundStyle(GardenColor.moss)
                    .accessibilityHidden(true)
                Text(log.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GardenColor.ink)
                Spacer(minLength: 0)
                Button {
                    loadIntoForm(log)
                } label: {
                    Image(systemName: "pencil")
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .foregroundStyle(GardenColor.moss)
                .accessibilityLabel("Edit log from \(log.date.formatted(date: .abbreviated, time: .omitted))")
                Button(role: .destructive) {
                    logToDelete = log
                } label: {
                    Image(systemName: "trash")
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.red)
                .accessibilityLabel("Delete log from \(log.date.formatted(date: .abbreviated, time: .omitted))")
            }

            if !log.symptoms.isEmpty {
                FlowChips(items: log.symptoms)
            }

            HStack(spacing: 16) {
                if let weight = log.weightKg {
                    Label(String(format: "%.1f kg", weight), systemImage: "scalemass.fill")
                        .font(.subheadline)
                        .foregroundStyle(GardenColor.inkMuted)
                }
                if let moodValue = log.mood,
                   let option = moodOptions.first(where: { $0.value == moodValue }) {
                    Label(option.label, systemImage: option.symbol)
                        .font(.subheadline)
                        .foregroundStyle(GardenColor.inkMuted)
                }
                Spacer(minLength: 0)
            }

            if !log.note.isEmpty {
                Text(log.note)
                    .font(.body)
                    .foregroundStyle(GardenColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .gardenCard()
    }

    // MARK: Actions

    private func saveEntry() {
        let entry = LogEntry(
            id: editingID ?? UUID(),
            date: editingID == nil
                ? Date()
                : (store.logs.first(where: { $0.id == editingID })?.date ?? Date()),
            symptoms: symptomOptions.filter { selectedSymptoms.contains($0) },
            weightKg: includeWeight ? (weightKg * 10).rounded() / 10 : nil,
            mood: mood > 0 ? mood : nil,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        if let index = store.logs.firstIndex(where: { $0.id == entry.id }) {
            store.logs[index] = entry
        } else {
            store.logs.append(entry)
        }
        store.save()
        noteFocused = false
        resetForm()
        justSaved = true
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            justSaved = false
        }
    }

    private func loadIntoForm(_ log: LogEntry) {
        editingID = log.id
        selectedSymptoms = Set(log.symptoms)
        mood = log.mood ?? 0
        includeWeight = log.weightKg != nil
        if let weight = log.weightKg {
            weightKg = weight
        }
        note = log.note
        justSaved = false
    }

    private func resetForm() {
        editingID = nil
        selectedSymptoms = []
        mood = 0
        includeWeight = false
        note = ""
    }
}

/// Simple wrapping chip row for history entries.
private struct FlowChips: View {
    let items: [String]

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 96), spacing: 8)],
            alignment: .leading,
            spacing: 8
        ) {
            ForEach(items, id: \.self) { item in
                Text(item)
                    .font(.caption.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 32)
                    .padding(.horizontal, 6)
                    .foregroundStyle(GardenColor.inkMuted)
                    .background(Capsule().fill(GardenColor.sage.opacity(0.30)))
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Symptoms: \(items.joined(separator: ", "))")
    }
}
