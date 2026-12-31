import SwiftUI

/// First-run setup (also reused when editing dates from More).
///
/// Three inclusive ways to date the pregnancy — last period, a scan, or a
/// known due date — with the estimated due date and current week previewed
/// live. Name is optional; nothing here assumes who is carrying, who is
/// reading, or how the pregnancy began.
struct OnboardingView: View {
    /// Called after saving (or closing when a profile already exists), so
    /// the presenter can dismiss / leave the forced-onboarding state.
    var onComplete: (() -> Void)? = nil

    @EnvironmentObject private var store: GardenStore
    @Environment(\.dismiss) private var dismiss

    @State private var displayName: String = ""
    @State private var method: DatingMethod = .dueDate
    @State private var dueDate: Date = Calendar.current.date(byAdding: .day, value: 196, to: Date()) ?? Date()
    @State private var lastPeriodDate: Date = Calendar.current.date(byAdding: .day, value: -84, to: Date()) ?? Date()
    @State private var scanDate: Date = Date()
    @State private var scanWeeks: Int = 12
    @State private var scanDays: Int = 0
    @State private var didPrefill: Bool = false

    private var calendar: Calendar { Calendar.current }

    private var estimatedDueDate: Date {
        switch method {
        case .lastPeriod:
            return WeekEngine.dueDate(fromLMP: lastPeriodDate, calendar: calendar)
        case .scan:
            return WeekEngine.dueDate(scanDate: scanDate, weeks: scanWeeks, days: scanDays, calendar: calendar)
        case .dueDate:
            return WeekEngine.normalizedDueDate(dueDate, calendar: calendar)
        }
    }

    private var estimatedAge: (weeks: Int, days: Int, totalDays: Int) {
        WeekEngine.gestationalAge(dueDate: estimatedDueDate, on: Date(), calendar: calendar)
    }

    /// Gentle sanity check only — dates outside the usual range still save,
    /// because clinicians' dates and individual situations vary.
    private var rangeNote: String? {
        let age = estimatedAge
        if age.totalDays < 0 {
            return "That due date has already passed. You can still save it, or check the date."
        }
        if age.weeks > 42 {
            return "That puts you past 42 weeks. You can still save it, or check the date."
        }
        if age.totalDays < 14 {
            return "Very early days — your tree starts growing from week 4."
        }
        return nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: GardenLayout.sectionSpacing) {
                header
                nameCard
                methodCard
                dateCard
                previewCard
                saveButton
                privacyNote
            }
            .padding(GardenLayout.pagePadding)
        }
        .gardenBackground()
        .navigationTitle(store.profile == nil ? "Welcome" : "Your dates")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if store.profile != nil {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { finish() }
                }
            }
        }
        .onAppear(perform: prefillIfNeeded)
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "tree.fill")
                .font(.largeTitle)
                .foregroundStyle(GardenColor.moss)
                .accessibilityHidden(true)
            Text("Plant your garden")
                .font(GardenFont.display)
                .foregroundStyle(GardenColor.ink)
            Text("Tell us your dates and your tree will grow with your pregnancy, week by week.")
                .font(GardenFont.body)
                .foregroundStyle(GardenColor.inkMuted)
        }
    }

    private var nameCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            GardenSectionHeader(title: "What should we call you?", systemImage: "person.crop.circle")
            TextField("Your name (optional)", text: $displayName)
                .textContentType(.givenName)
                .autocorrectionDisabled(false)
                .padding(12)
                .background(GardenColor.surfaceMuted)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityLabel("Your name, optional")
            Text("Only used for greetings in the app. Leave it blank if you prefer.")
                .font(.footnote)
                .foregroundStyle(GardenColor.inkMuted)
        }
        .gardenCard()
    }

    private var methodCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            GardenSectionHeader(title: "How would you like to date it?", systemImage: "calendar")
            methodOption(
                .dueDate,
                title: "I know my due date",
                detail: "From your clinician, midwife, or a previous scan.",
                systemImage: "flag.fill"
            )
            methodOption(
                .lastPeriod,
                title: "First day of last period",
                detail: "We estimate the due date 280 days from that day.",
                systemImage: "moonphase.new.moon"
            )
            methodOption(
                .scan,
                title: "From a scan",
                detail: "The date of a scan and how far along it measured.",
                systemImage: "waveform.path.ecg"
            )
        }
        .gardenCard()
    }

    private func methodOption(_ option: DatingMethod, title: String, detail: String, systemImage: String) -> some View {
        let isSelected = method == option
        return Button {
            method = option
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: systemImage)
                    .foregroundStyle(isSelected ? GardenColor.moss : GardenColor.inkMuted)
                    .frame(width: 28)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(GardenFont.headline)
                        .foregroundStyle(GardenColor.ink)
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(GardenColor.inkMuted)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? GardenColor.moss : GardenColor.border)
                    .accessibilityHidden(true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isSelected ? GardenColor.moss.opacity(0.10) : GardenColor.surfaceMuted.opacity(0.55))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(isSelected ? GardenColor.moss : GardenColor.border, lineWidth: isSelected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityHint(detail)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    @ViewBuilder
    private var dateCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            switch method {
            case .dueDate:
                GardenSectionHeader(title: "Your due date", systemImage: "flag.fill")
                DatePicker("Due date", selection: $dueDate, in: dueDateRange, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .tint(GardenColor.moss)
            case .lastPeriod:
                GardenSectionHeader(title: "First day of last period", systemImage: "moonphase.new.moon")
                DatePicker("Last period started", selection: $lastPeriodDate, in: pastDateRange, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .tint(GardenColor.moss)
            case .scan:
                GardenSectionHeader(title: "Your scan", systemImage: "waveform.path.ecg")
                DatePicker("Scan date", selection: $scanDate, in: pastDateRange, displayedComponents: .date)
                    .tint(GardenColor.moss)
                Stepper(value: $scanWeeks, in: 4...42) {
                    HStack {
                        Text("Measured")
                        Spacer()
                        Text("\(scanWeeks) weeks")
                            .monospacedDigit()
                            .foregroundStyle(GardenColor.inkMuted)
                    }
                }
                .accessibilityLabel("Scan measured weeks")
                .accessibilityValue("\(scanWeeks) weeks")
                Stepper(value: $scanDays, in: 0...6) {
                    HStack {
                        Text("Plus")
                        Spacer()
                        Text("\(scanDays) days")
                            .monospacedDigit()
                            .foregroundStyle(GardenColor.inkMuted)
                    }
                }
                .accessibilityLabel("Scan measured extra days")
                .accessibilityValue("\(scanDays) days")
            }
        }
        .gardenCard()
    }

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            GardenSectionHeader(title: "Your garden so far", systemImage: "leaf.fill")
            TreeView(week: min(max(estimatedAge.weeks, 4), 40), showsPreviewControls: false)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("Week \(max(estimatedAge.weeks, 0))")
                    .font(GardenFont.title)
                    .monospacedDigit()
                    .foregroundStyle(GardenColor.ink)
                Text("+\(max(estimatedAge.days, 0)) days")
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(GardenColor.inkMuted)
                Spacer()
                GardenChip(text: trimesterLabel, tint: GardenColor.moss)
            }
            Text("Estimated due date: \(estimatedDueDate.formatted(date: .long, time: .omitted))")
                .font(GardenFont.body)
                .foregroundStyle(GardenColor.ink)
            Text("All dates are estimates. Your clinician or midwife may adjust them after a scan — you can update them any time in More.")
                .font(.footnote)
                .foregroundStyle(GardenColor.inkMuted)
            if let rangeNote {
                Label(rangeNote, systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundStyle(GardenColor.clay)
            }
        }
        .gardenCard()
    }

    private var trimesterLabel: String {
        switch WeekEngine.trimester(weeks: max(estimatedAge.weeks, 0)) {
        case 1: return "First trimester"
        case 2: return "Second trimester"
        default: return "Third trimester"
        }
    }

    private var saveButton: some View {
        Button {
            save()
        } label: {
            Label(store.profile == nil ? "Start growing" : "Save changes", systemImage: "leaf.fill")
                .font(GardenFont.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .buttonStyle(.borderedProminent)
        .tint(GardenColor.moss)
        .controlSize(.large)
    }

    private var privacyNote: some View {
        Label(
            "Your dates and logs stay on this device. Nothing is shared, and you can pause or delete everything at any time in More.",
            systemImage: "lock.fill"
        )
        .font(.footnote)
        .foregroundStyle(GardenColor.inkMuted)
    }

    // MARK: - Date ranges (always include the current selection)

    private var dueDateRange: ClosedRange<Date> {
        let lower = calendar.date(byAdding: .day, value: -60, to: Date()) ?? Date()
        let upper = calendar.date(byAdding: .day, value: 320, to: Date()) ?? Date()
        return min(lower, dueDate)...max(upper, dueDate)
    }

    private var pastDateRange: ClosedRange<Date> {
        let lower = calendar.date(byAdding: .day, value: -320, to: Date()) ?? Date()
        let earliest = min(lower, lastPeriodDate, scanDate)
        return earliest...Date()
    }

    // MARK: - Actions

    private func prefillIfNeeded() {
        guard !didPrefill else { return }
        didPrefill = true
        guard let profile = store.profile else { return }
        displayName = profile.displayName
        method = profile.datingMethod
        dueDate = profile.dueDate
        if let lastPeriod = profile.lastPeriodDate {
            lastPeriodDate = lastPeriod
        }
        if let scan = profile.scanDate {
            scanDate = scan
        }
        scanWeeks = min(max(profile.scanWeeks, 4), 42)
        scanDays = min(max(profile.scanDays, 0), 6)
    }

    private func save() {
        store.profile = PregnancyProfile(
            dueDate: estimatedDueDate,
            datingMethod: method,
            lastPeriodDate: method == .lastPeriod ? lastPeriodDate : store.profile?.lastPeriodDate,
            scanDate: method == .scan ? scanDate : store.profile?.scanDate,
            scanWeeks: scanWeeks,
            scanDays: scanDays,
            displayName: displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        store.save()
        finish()
    }

    private func finish() {
        if let onComplete {
            onComplete()
        } else {
            dismiss()
        }
    }
}
