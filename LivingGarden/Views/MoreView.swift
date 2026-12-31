import SwiftUI

/// More: profile and dating, appearance, privacy (Face ID, discreet
/// notifications, privacy policy), export, warning signs, the gentle
/// pause, and delete-everything.
struct MoreView: View {
    @EnvironmentObject private var store: GardenStore

    // Profile editing state, seeded from the store on appear.
    @State private var displayName: String = ""
    @State private var datingMethod: DatingMethod = .dueDate
    @State private var dueDate: Date = Date().addingTimeInterval(180 * 24 * 60 * 60)
    @State private var lastPeriodDate: Date = Date().addingTimeInterval(-60 * 24 * 60 * 60)
    @State private var scanDate: Date = Date()
    @State private var scanWeeks: Int = 12
    @State private var scanDays: Int = 0
    @State private var profileLoaded: Bool = false
    @State private var profileSaved: Bool = false

    @State private var faceIDMessage: String? = nil
    @State private var showPauseSheet: Bool = false
    @State private var showDeleteConfirm: Bool = false
    @State private var showSampleConfirm: Bool = false
    #if DEBUG
    @State private var debugPush: String? = UserDefaults.standard.string(forKey: "debugScreen")
    #endif

    private var computedDueDate: Date {
        let calendar = Calendar.current
        let raw: Date
        switch datingMethod {
        case .dueDate:
            raw = dueDate
        case .lastPeriod:
            raw = WeekEngine.dueDate(fromLMP: lastPeriodDate, calendar: calendar)
        case .scan:
            raw = WeekEngine.dueDate(scanDate: scanDate, weeks: scanWeeks, days: scanDays, calendar: calendar)
        }
        return WeekEngine.normalizedDueDate(raw, calendar: calendar)
    }

    private var exportText: String {
        ExportService.summary(
            profile: store.profile,
            logs: store.logs,
            appointments: store.appointments,
            questions: store.questions,
            kickSessions: store.kickSessions,
            contractionSessions: store.contractionSessions
        )
    }

    var body: some View {
            ZStack {
                VerdantBackdrop()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VerdantHeader(
                            title: "More",
                            subtitle: "Your profile, privacy, and the quiet corners of the garden.",
                            symbol: "ellipsis.circle.fill"
                        )

                        if store.isPaused {
                            pausedCard
                        }

                        profileCard
                        appearanceCard
                        privacyCard
                        exportCard
                        safetyCard
                        clinicianCard
                        if !store.isPaused {
                            pauseCard
                        }
                        dangerCard
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                }
            }
            .navigationTitle("More")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                loadProfileIntoForm()
                #if DEBUG
                if debugPush == "loss" { showPauseSheet = true }
                #endif
            }
            #if DEBUG
            .navigationDestination(isPresented: Binding(get: { debugPush == "privacy" }, set: { if !$0 { debugPush = nil } })) { PrivacyPolicyView() }
            .navigationDestination(isPresented: Binding(get: { debugPush == "warnings" }, set: { if !$0 { debugPush = nil } })) { SafetyView() }
            #endif
            .sheet(isPresented: $showPauseSheet) {
                PauseSheetView()
                    .environmentObject(store)
            }
            .confirmationDialog(
                "Delete everything?",
                isPresented: $showDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button("Delete all my data", role: .destructive) {
                    NotificationService.cancelAll()
                    store.deleteAll()
                    profileLoaded = false
                    loadProfileIntoForm()
                }
                Button("Keep my data", role: .cancel) {}
            } message: {
                Text("This permanently deletes your profile, logs, appointments, questions, and counting sessions from this phone, and cancels all reminders. There is no copy anywhere else, so it cannot be undone.")
            }
            .confirmationDialog(
                "Load sample data?",
                isPresented: $showSampleConfirm,
                titleVisibility: .visible
            ) {
                Button("Load sample data") {
                    store.loadSampleData()
                    profileLoaded = false
                    loadProfileIntoForm()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Sample data is for exploring the app. It may replace what is here now.")
            }
    }

    // MARK: Paused state

    private var pausedCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "moon.zzz.fill")
                    .font(.title2)
                    .foregroundStyle(GardenColor.inkMuted)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Tracking is paused")
                        .font(.headline)
                        .foregroundStyle(GardenColor.ink)
                    Text("The garden is resting. No weekly updates and no reminders will be sent while paused. Your records stay on this phone, only for you.")
                        .font(.subheadline)
                        .foregroundStyle(GardenColor.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            Button {
                store.resumeTracking()
                Task { @MainActor in
                    await NotificationService.rescheduleAll(
                        appointments: store.appointments,
                        discreet: store.discreetNotifications)
                }
            } label: {
                Label("Resume tracking", systemImage: "sun.max.fill")
            }
            .buttonStyle(VerdantButtonStyle())
            Text("Resuming restarts weekly updates and appointment reminders. Deleting everything is at the bottom of this screen, whenever you are ready — there is no hurry either way.")
                .font(.caption)
                .foregroundStyle(GardenColor.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .gardenCard()
    }

    // MARK: Profile & dating

    private var profileCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            GardenSectionHeader(title: "Your profile")

            VStack(alignment: .leading, spacing: 8) {
                fieldLabel("Your name (optional)")
                TextField("What shall the garden call you?", text: $displayName)
                    .textContentType(.name)
                    .padding(12)
                    .background(fieldBackground)
                    .accessibilityLabel("Your name")
            }

            VStack(alignment: .leading, spacing: 8) {
                fieldLabel("How was your due date worked out?")
                Picker("Dating method", selection: $datingMethod) {
                    Text("Last period").tag(DatingMethod.lastPeriod)
                    Text("Dating scan").tag(DatingMethod.scan)
                    Text("Due date").tag(DatingMethod.dueDate)
                }
                .pickerStyle(.segmented)
                .frame(minHeight: 44)
            }

            switch datingMethod {
            case .lastPeriod:
                dateRow(
                    label: "First day of your last period",
                    selection: $lastPeriodDate,
                    range: Date().addingTimeInterval(-320 * 24 * 60 * 60)...Date()
                )
            case .scan:
                dateRow(
                    label: "Scan date",
                    selection: $scanDate,
                    range: Date().addingTimeInterval(-320 * 24 * 60 * 60)...Date()
                )
                HStack(spacing: 12) {
                    Stepper(value: $scanWeeks, in: 4...42) {
                        Text("\(scanWeeks) weeks")
                            .font(.body.monospacedDigit())
                            .foregroundStyle(GardenColor.ink)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .accessibilityLabel("Weeks pregnant at scan: \(scanWeeks)")
                    Stepper(value: $scanDays, in: 0...6) {
                        Text("\(scanDays) days")
                            .font(.body.monospacedDigit())
                            .foregroundStyle(GardenColor.ink)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .accessibilityLabel("Extra days at scan: \(scanDays)")
                }
                Text("How far along the scan measured you on that date.")
                    .font(.caption)
                    .foregroundStyle(GardenColor.inkMuted)
            case .dueDate:
                dateRow(
                    label: "Due date from your care team",
                    selection: $dueDate,
                    range: Date().addingTimeInterval(-30 * 24 * 60 * 60)...Date().addingTimeInterval(320 * 24 * 60 * 60)
                )
            }

            HStack(spacing: 10) {
                Image(systemName: "calendar.badge.checkmark")
                    .foregroundStyle(GardenColor.moss)
                    .accessibilityHidden(true)
                Text("Due date: \(computedDueDate.formatted(date: .abbreviated, time: .omitted)) · week \(verdantCurrentWeek(dueDate: computedDueDate)) today")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GardenColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)

            Text("Dating from a scan is usually the most accurate. If your care team gives you a different due date, use that one — this app never overrides their dating.")
                .font(.caption)
                .foregroundStyle(GardenColor.inkMuted)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                saveProfile()
            } label: {
                Label(profileSaved ? "Profile saved" : "Save profile",
                      systemImage: profileSaved ? "checkmark.circle.fill" : "leaf.fill")
            }
            .buttonStyle(VerdantButtonStyle())
            .sensoryFeedback(.success, trigger: profileSaved)
        }
        .gardenCard()
    }

    // MARK: Appearance

    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            GardenSectionHeader(title: "Appearance")
            Picker("Theme", selection: themeBinding) {
                Label("Auto", systemImage: "circle.lefthalf.filled").tag("auto")
                Label("Day", systemImage: "sun.max.fill").tag("light")
                Label("Night", systemImage: "moon.stars.fill").tag("dark")
            }
            .pickerStyle(.segmented)
            .frame(minHeight: 44)
            .accessibilityLabel("Garden theme")
            Text("Auto follows the time of day — the garden wakes with the light and rests at night.")
                .font(.caption)
                .foregroundStyle(GardenColor.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .gardenCard()
    }

    private var themeBinding: Binding<String> {
        Binding(
            get: {
                switch store.themeRaw.lowercased() {
                case "day", "light": return "light"
                case "night", "dark": return "dark"
                default: return "auto"
                }
            },
            set: { newValue in
                store.themeRaw = newValue
                store.save()
            }
        )
    }

    // MARK: Privacy

    private var privacyCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            GardenSectionHeader(title: "Privacy & security")

            Toggle(isOn: faceIDBinding) {
                VStack(alignment: .leading, spacing: 2) {
                    Label("Require \(BiometricService.biometryName)", systemImage: "faceid")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(GardenColor.ink)
                    Text(BiometricService.canUseBiometrics()
                        ? "Ask for \(BiometricService.biometryName) (or your passcode) when the app opens."
                        : "\(BiometricService.biometryName) is not set up on this phone yet.")
                        .font(.caption)
                        .foregroundStyle(GardenColor.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .tint(GardenColor.moss)
            .frame(minHeight: 44)
            .disabled(!BiometricService.canUseBiometrics() && !store.faceIDEnabled)

            if let faceIDMessage {
                Text(faceIDMessage)
                    .font(.subheadline)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            Toggle(isOn: discreetBinding) {
                VStack(alignment: .leading, spacing: 2) {
                    Label("Discreet notifications", systemImage: "bell.badge.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(GardenColor.ink)
                    Text("Reminders say only “You have something coming up” — no mention of pregnancy, appointment titles, or places on your lock screen.")
                        .font(.caption)
                        .foregroundStyle(GardenColor.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .tint(GardenColor.moss)
            .frame(minHeight: 44)

            Divider()

            NavigationLink {
                PrivacyPolicyView()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "lock.shield.fill")
                        .foregroundStyle(GardenColor.moss)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Privacy policy")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(GardenColor.ink)
                        Text("On-device only. No account, no ads, no tracking.")
                            .font(.caption)
                            .foregroundStyle(GardenColor.inkMuted)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .foregroundStyle(GardenColor.moss)
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Privacy policy. On-device only, no account, no ads, no tracking.")
        }
        .gardenCard()
    }

    private var faceIDBinding: Binding<Bool> {
        Binding(
            get: { store.faceIDEnabled },
            set: { enabled in
                if enabled {
                    Task { @MainActor in
                        let success = await BiometricService.authenticate(
                            reason: "Confirm it is you to turn on \(BiometricService.biometryName) for Living Garden")
                        if success {
                            store.faceIDEnabled = true
                            store.save()
                            faceIDMessage = nil
                        } else {
                            faceIDMessage = "\(BiometricService.biometryName) was not confirmed, so the lock stays off."
                        }
                    }
                } else {
                    store.faceIDEnabled = false
                    store.save()
                    faceIDMessage = nil
                }
            }
        )
    }

    private var discreetBinding: Binding<Bool> {
        Binding(
            get: { store.discreetNotifications },
            set: { enabled in
                store.discreetNotifications = enabled
                store.save()
                if !store.isPaused {
                    Task { @MainActor in
                        await NotificationService.rescheduleAll(
                            appointments: store.appointments, discreet: enabled)
                    }
                }
            }
        )
    }

    // MARK: Export

    private var exportCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            GardenSectionHeader(title: "Share a summary")
            Text("A plain-text summary of your due date, appointments, questions, logs, and counting sessions — handy to show your doctor or midwife. It is made on your phone; you choose where it goes.")
                .font(.subheadline)
                .foregroundStyle(GardenColor.inkMuted)
                .fixedSize(horizontal: false, vertical: true)

            ShareLink(item: exportText) {
                Label("Share summary", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(VerdantButtonStyle())
            .accessibilityLabel("Share a text summary of your records")

            DisclosureGroup {
                Text(exportText)
                    .font(.caption.monospaced())
                    .foregroundStyle(GardenColor.ink)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(fieldBackground)
            } label: {
                Text("Preview the summary")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GardenColor.inkMuted)
                    .frame(minHeight: 44)
            }
            .tint(GardenColor.moss)
        }
        .gardenCard()
    }

    // MARK: Safety & clinician flag

    private var safetyCard: some View {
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
                    Text("Warning signs")
                        .font(.headline)
                        .foregroundStyle(GardenColor.ink)
                    Text("When to call your doctor, midwife, or maternity unit now.")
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
    }

    private var clinicianCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "stethoscope")
                .foregroundStyle(GardenColor.gold)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text("About the medical content")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GardenColor.ink)
                Text("Week-by-week and warning-sign content is sourced from the NHS, ACOG, and WHO, with links and review dates shown in the app. Clinician review flag: this content needs review by a qualified clinician before release. This app does not diagnose and never replaces your care team.")
                    .font(.subheadline)
                    .foregroundStyle(GardenColor.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .gardenCard()
        .accessibilityElement(children: .combine)
    }

    // MARK: Pause & delete

    private var pauseCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            GardenSectionHeader(title: "Pause tracking")
            Text("If your pregnancy has ended, or you simply need quiet, you can pause everything. Weekly updates stop and reminders are cancelled. Nothing is deleted unless you choose that.")
                .font(.subheadline)
                .foregroundStyle(GardenColor.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                showPauseSheet = true
            } label: {
                Label("Pause tracking", systemImage: "moon.zzz.fill")
            }
            .buttonStyle(VerdantButtonStyle(filled: false))
        }
        .gardenCard()
    }

    private var dangerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            GardenSectionHeader(title: "Your data")
            Button {
                showSampleConfirm = true
            } label: {
                Label("Load sample data", systemImage: "sprout.fill")
            }
            .buttonStyle(VerdantButtonStyle(filled: false))
            Text("Sample data is only for exploring the app and is clearly not your real record.")
                .font(.caption)
                .foregroundStyle(GardenColor.inkMuted)

            Divider()

            Button(role: .destructive) {
                showDeleteConfirm = true
            } label: {
                Label("Delete everything", systemImage: "trash.fill")
            }
            .buttonStyle(VerdantButtonStyle(filled: false))
            .foregroundStyle(.red)
            Text("Deletes your profile, logs, appointments, questions, and sessions from this phone and cancels all reminders. There is no copy anywhere else.")
                .font(.caption)
                .foregroundStyle(GardenColor.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .gardenCard()
    }

    // MARK: Helpers

    private var fieldBackground: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(GardenColor.surfaceMuted.opacity(0.85))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(GardenColor.moss.opacity(0.35), lineWidth: 1)
            )
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(GardenColor.inkMuted)
    }

    private func dateRow(label: String, selection: Binding<Date>, range: ClosedRange<Date>) -> some View {
        HStack(spacing: 12) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(GardenColor.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            DatePicker(label, selection: selection, in: range, displayedComponents: [.date])
                .labelsHidden()
        }
        .frame(minHeight: 48)
    }

    private func loadProfileIntoForm() {
        guard !profileLoaded else { return }
        profileLoaded = true
        guard let profile = store.profile else { return }
        displayName = profile.displayName
        datingMethod = profile.datingMethod
        dueDate = profile.dueDate
        if let lastPeriodDateValue = profile.lastPeriodDate {
            lastPeriodDate = lastPeriodDateValue
        }
        if let scanDateValue = profile.scanDate {
            scanDate = scanDateValue
        }
        scanWeeks = profile.scanWeeks
        scanDays = profile.scanDays
    }

    private func saveProfile() {
        store.profile = PregnancyProfile(
            dueDate: computedDueDate,
            datingMethod: datingMethod,
            lastPeriodDate: datingMethod == .lastPeriod ? lastPeriodDate : store.profile?.lastPeriodDate,
            scanDate: datingMethod == .scan ? scanDate : store.profile?.scanDate,
            scanWeeks: scanWeeks,
            scanDays: scanDays,
            displayName: displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        store.save()
        profileSaved = true
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            profileSaved = false
        }
    }
}

// MARK: - Gentle pause sheet

/// The loss-aware pause: stops updates and notifications, keeps data
/// unless the user chooses deletion, and offers resume at any time.
private struct PauseSheetView: View {
    @EnvironmentObject private var store: GardenStore
    @Environment(\.dismiss) private var dismiss: DismissAction
    @State private var showDeleteConfirm: Bool = false

    var body: some View {
        NavigationStack {
            ZStack {
                VerdantBackdrop()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VerdantHeader(
                            title: "Pause the garden",
                            subtitle: "Take all the quiet you need. Nothing here will ask anything of you.",
                            symbol: "moon.stars.fill"
                        )

                        VStack(alignment: .leading, spacing: 12) {
                            Text("If your pregnancy has ended, we are so sorry. Pausing stops weekly updates and cancels every reminder, so nothing arrives uninvited.")
                                .font(.body)
                                .foregroundStyle(GardenColor.ink)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("Your records stay on this phone, private to you. You can resume tracking, export a summary, or delete everything — today, later, or never. There is no right choice and no hurry.")
                                .font(.subheadline)
                                .foregroundStyle(GardenColor.inkMuted)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("If you need support now, please contact your doctor, midwife, or a local support line. If you have thoughts of harming yourself, call your local emergency number now.")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(GardenColor.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .gardenCard()

                        Button {
                            NotificationService.cancelAll()
                            store.pauseTracking()
                            dismiss()
                        } label: {
                            Label("Pause updates and reminders", systemImage: "moon.zzz.fill")
                        }
                        .buttonStyle(VerdantButtonStyle())

                        Button {
                            dismiss()
                        } label: {
                            Label("Not now — keep tracking", systemImage: "sun.max.fill")
                        }
                        .buttonStyle(VerdantButtonStyle(filled: false))

                        Button(role: .destructive) {
                            showDeleteConfirm = true
                        } label: {
                            Label("Delete everything instead", systemImage: "trash.fill")
                        }
                        .buttonStyle(VerdantButtonStyle(filled: false))
                        .foregroundStyle(.red)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                }
            }
            .navigationTitle("Pause tracking")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .confirmationDialog(
                "Delete everything?",
                isPresented: $showDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button("Delete all my data", role: .destructive) {
                    NotificationService.cancelAll()
                    store.deleteAll()
                    dismiss()
                }
                Button("Keep my data", role: .cancel) {}
            } message: {
                Text("This permanently deletes your profile, logs, appointments, questions, and sessions from this phone. There is no copy anywhere else, so it cannot be undone.")
            }
        }
    }
}

// MARK: - Privacy policy

private struct PrivacyPolicyView: View {
    private let sections: [(title: String, body: String)] = [
        ("The short version",
         "Living Garden keeps everything on your phone. There is no account, no advertising, no tracking, and no server that receives your pregnancy records."),
        ("What the app stores",
         "Your profile and due date, daily logs, appointments, questions for your care team, and movement/contraction counting sessions. All of it is stored locally on this device."),
        ("What leaves your phone",
         "Nothing, unless you choose to share. The Share summary button creates a text summary on your phone and hands it to the app or person you pick. Links to NHS, ACOG, and WHO open in your browser."),
        ("Notifications",
         "Appointment reminders are scheduled locally by iOS. With discreet notifications on, reminders do not mention pregnancy, appointment titles, or locations. Pausing tracking or deleting your data cancels all reminders."),
        ("Face ID / Touch ID",
         "If you turn on the biometric lock, iOS checks your face or fingerprint on the device. The app never sees or stores biometric data."),
        ("Deleting your data",
         "“Delete everything” in More removes your profile, logs, appointments, questions, and sessions from the app and cancels reminders. Because there is no cloud copy, deletion cannot be undone."),
        ("Medical content",
         "Health information is sourced from the NHS, ACOG, and WHO with links and review dates. It needs review by a qualified clinician before release, does not diagnose, and never replaces your doctor, midwife, or maternity unit.")
    ]

    var body: some View {
        ZStack {
            VerdantBackdrop()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VerdantHeader(
                        title: "Privacy policy",
                        subtitle: "On-device only. No account, no ads, no tracking — privacy by architecture.",
                        symbol: "lock.shield.fill"
                    )
                    ForEach(sections, id: \.title) { section in
                        VStack(alignment: .leading, spacing: 8) {
                            GardenSectionHeader(title: section.title)
                            Text(section.body)
                                .font(.subheadline)
                                .foregroundStyle(GardenColor.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .gardenCard()
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
        }
        .navigationTitle("Privacy policy")
        .navigationBarTitleDisplayMode(.inline)
    }
}
