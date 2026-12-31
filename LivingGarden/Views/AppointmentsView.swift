import SwiftUI

/// Appointments with discreet local reminders, plus doctor questions
/// to ask at the next visit. Reached from Tools.
struct AppointmentsView: View {
    @EnvironmentObject private var store: GardenStore

    /// When true (from the Tools "Doctor questions" card), the screen
    /// opens scrolled to the questions section.
    var focusQuestions: Bool = false

    @State private var editingAppointment: Appointment? = nil
    @State private var isAddingAppointment: Bool = false
    @State private var appointmentToDelete: Appointment? = nil
    @State private var newQuestion: String = ""
    @State private var reminderMessage: String? = nil
    @FocusState private var questionFocused: Bool

    private var upcoming: [Appointment] {
        store.appointments
            .filter { $0.date >= Date().addingTimeInterval(-60 * 60) }
            .sorted { $0.date < $1.date }
    }

    private var past: [Appointment] {
        store.appointments
            .filter { $0.date < Date().addingTimeInterval(-60 * 60) }
            .sorted { $0.date > $1.date }
    }

    private var sortedQuestions: [DoctorQuestion] {
        store.questions.sorted { lhs, rhs in
            if lhs.isAsked != rhs.isAsked {
                return !lhs.isAsked
            }
            return lhs.createdAt < rhs.createdAt
        }
    }

    var body: some View {
        ZStack {
            VerdantBackdrop()
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VerdantHeader(
                            title: "Appointments",
                            subtitle: "Visits, scans, and the questions you want to ask — kept in one quiet place.",
                            symbol: "calendar"
                        )

                        if store.isPaused {
                            VerdantPausedBanner()
                        }

                        Button {
                            isAddingAppointment = true
                        } label: {
                            Label("Add appointment", systemImage: "plus.circle.fill")
                        }
                        .buttonStyle(VerdantButtonStyle())

                        if let reminderMessage {
                            HStack(spacing: 10) {
                                Image(systemName: "bell.slash.fill")
                                    .foregroundStyle(GardenColor.gold)
                                    .accessibilityHidden(true)
                                Text(reminderMessage)
                                    .font(.subheadline)
                                    .foregroundStyle(GardenColor.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                            }
                            .gardenCard()
                            .accessibilityElement(children: .combine)
                        }

                        GardenSectionHeader(title: "Coming up")
                        if upcoming.isEmpty {
                            emptyCard(
                                symbol: "calendar.badge.plus",
                                title: "No appointments yet",
                                text: "Add your next visit or scan and the garden will keep it here, with a gentle reminder if you want one."
                            )
                        } else {
                            ForEach(upcoming) { appointment in
                                appointmentCard(appointment)
                            }
                        }

                        if !past.isEmpty {
                            GardenSectionHeader(title: "Past visits")
                            ForEach(past) { appointment in
                                appointmentCard(appointment)
                            }
                        }

                        questionsSection
                            .id("doctorQuestions")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                }
                .onAppear {
                    if focusQuestions {
                        proxy.scrollTo("doctorQuestions", anchor: .top)
                    }
                }
            }
        }
        .navigationTitle("Appointments")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isAddingAppointment = true
                } label: {
                    Label("Add appointment", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $isAddingAppointment) {
            AppointmentFormView(appointment: nil)
                .environmentObject(store)
        }
        .sheet(item: $editingAppointment) { appointment in
            AppointmentFormView(appointment: appointment)
                .environmentObject(store)
        }
        .confirmationDialog(
            "Delete this appointment?",
            isPresented: Binding(
                get: { appointmentToDelete != nil },
                set: { if !$0 { appointmentToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete appointment", role: .destructive) {
                if let appointmentToDelete {
                    NotificationService.cancelAppointmentReminder(id: appointmentToDelete.id)
                    store.appointments.removeAll { $0.id == appointmentToDelete.id }
                    store.save()
                }
                appointmentToDelete = nil
            }
            Button("Keep it", role: .cancel) { appointmentToDelete = nil }
        }
    }

    // MARK: Appointment card

    private func appointmentCard(_ appointment: Appointment) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 14) {
                VStack(spacing: 2) {
                    Text(appointment.date.formatted(.dateTime.day()))
                        .font(.title2.bold().monospacedDigit())
                        .foregroundStyle(GardenColor.background)
                    Text(appointment.date.formatted(.dateTime.month(.abbreviated)))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(GardenColor.background)
                }
                .frame(width: 58, height: 64)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(LinearGradient(
                            colors: [GardenColor.moss, GardenColor.ink],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing))
                )
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text(appointment.title.isEmpty ? "Appointment" : appointment.title)
                        .font(.headline)
                        .foregroundStyle(GardenColor.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(appointment.date.formatted(date: .abbreviated, time: .shortened))
                        .font(.subheadline)
                        .foregroundStyle(GardenColor.inkMuted)
                    if !appointment.location.isEmpty {
                        Label(appointment.location, systemImage: "mappin.and.ellipse")
                            .font(.subheadline)
                            .foregroundStyle(GardenColor.inkMuted)
                    }
                    if !appointment.notes.isEmpty {
                        Text(appointment.notes)
                            .font(.subheadline)
                            .foregroundStyle(GardenColor.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 0)
            }

            Divider()

            HStack(spacing: 8) {
                Toggle(isOn: reminderBinding(for: appointment)) {
                    Label("Remind me", systemImage: "bell.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(GardenColor.inkMuted)
                }
                .tint(GardenColor.moss)
                .frame(minHeight: 44)
                .accessibilityHint(store.discreetNotifications
                    ? "Reminder wording is discreet and does not mention pregnancy"
                    : "Reminder shows the appointment title")

                Button {
                    editingAppointment = appointment
                } label: {
                    Image(systemName: "pencil")
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .foregroundStyle(GardenColor.moss)
                .accessibilityLabel("Edit \(appointment.title)")

                Button(role: .destructive) {
                    appointmentToDelete = appointment
                } label: {
                    Image(systemName: "trash")
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.red)
                .accessibilityLabel("Delete \(appointment.title)")
            }

            if appointment.reminderEnabled {
                Text(store.discreetNotifications
                    ? "Reminder the day before (or an hour before if sooner), worded discreetly — no mention of pregnancy, the title, or the place."
                    : "Reminder the day before (or an hour before if sooner). Turn on discreet notifications in More to hide the details.")
                    .font(.caption)
                    .foregroundStyle(GardenColor.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .gardenCard()
    }

    private func reminderBinding(for appointment: Appointment) -> Binding<Bool> {
        Binding(
            get: {
                store.appointments.first(where: { $0.id == appointment.id })?.reminderEnabled
                    ?? appointment.reminderEnabled
            },
            set: { enabled in
                guard let index = store.appointments.firstIndex(where: { $0.id == appointment.id }) else {
                    return
                }
                store.appointments[index].reminderEnabled = enabled
                store.save()
                let updated = store.appointments[index]
                Task { @MainActor in
                    if enabled {
                        let scheduled = await NotificationService.scheduleAppointmentReminder(
                            for: updated, discreet: store.discreetNotifications)
                        if !scheduled {
                            reminderMessage = "Reminders are off for Living Garden in iOS Settings, so this reminder could not be set. The appointment is still saved here."
                        } else {
                            reminderMessage = nil
                        }
                    } else {
                        NotificationService.cancelAppointmentReminder(id: updated.id)
                    }
                }
            }
        )
    }

    // MARK: Doctor questions

    private var questionsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            GardenSectionHeader(title: "Questions for your doctor or midwife")
            Text("Jot them down as they come to you, then tick them off at your visit.")
                .font(.subheadline)
                .foregroundStyle(GardenColor.inkMuted)

            HStack(spacing: 10) {
                TextField("Type a question…", text: $newQuestion, axis: .vertical)
                    .lineLimit(1...3)
                    .focused($questionFocused)
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(GardenColor.surfaceMuted.opacity(0.85))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(GardenColor.moss.opacity(0.35), lineWidth: 1)
                    )
                    .accessibilityLabel("New question")
                Button {
                    addQuestion()
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title)
                        .frame(width: 48, height: 48)
                }
                .buttonStyle(.plain)
                .foregroundStyle(GardenColor.moss)
                .disabled(newQuestion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityLabel("Add question")
            }

            if sortedQuestions.isEmpty {
                emptyCard(
                    symbol: "questionmark.bubble.fill",
                    title: "No questions yet",
                    text: "Anything you are wondering about — symptoms, birth plans, feeding — can wait here until your next visit."
                )
            } else {
                ForEach(sortedQuestions) { question in
                    questionRow(question)
                }
            }
        }
        .gardenCard()
    }

    private func questionRow(_ question: DoctorQuestion) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Button {
                guard let index = store.questions.firstIndex(where: { $0.id == question.id }) else {
                    return
                }
                store.questions[index].isAsked.toggle()
                store.save()
            } label: {
                Image(systemName: question.isAsked ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(question.isAsked ? GardenColor.moss : GardenColor.inkMuted)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(question.isAsked
                ? "Asked: \(question.text). Tap to mark not asked."
                : "Not asked yet: \(question.text). Tap to mark asked.")
            .accessibilityAddTraits(question.isAsked ? [.isSelected] : [])

            Text(question.text)
                .font(.body)
                .foregroundStyle(question.isAsked ? GardenColor.inkMuted : GardenColor.ink)
                .strikethrough(question.isAsked)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 10)

            Spacer(minLength: 0)

            Button(role: .destructive) {
                store.questions.removeAll { $0.id == question.id }
                store.save()
            } label: {
                Image(systemName: "trash")
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.red)
            .accessibilityLabel("Delete question: \(question.text)")
        }
        .padding(.vertical, 2)
    }

    private func addQuestion() {
        let text = newQuestion.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        store.questions.append(DoctorQuestion(
            id: UUID(), text: text, isAsked: false, createdAt: Date()))
        store.save()
        newQuestion = ""
        questionFocused = false
    }

    private func emptyCard(symbol: String, title: String, text: String) -> some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(GardenColor.sage.opacity(0.35))
                    .frame(width: 72, height: 72)
                Image(systemName: symbol)
                    .font(.title)
                    .foregroundStyle(GardenColor.inkMuted)
            }
            .accessibilityHidden(true)
            Text(title)
                .font(.headline)
                .foregroundStyle(GardenColor.ink)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(GardenColor.inkMuted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .gardenCard()
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Add / edit form

private struct AppointmentFormView: View {
    @EnvironmentObject private var store: GardenStore
    @Environment(\.dismiss) private var dismiss: DismissAction

    /// nil when adding a new appointment.
    let appointment: Appointment?

    @State private var title: String = ""
    @State private var date: Date = Date().addingTimeInterval(24 * 60 * 60)
    @State private var location: String = ""
    @State private var notes: String = ""
    @State private var reminderEnabled: Bool = true
    @State private var reminderMessage: String? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                VerdantBackdrop()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VerdantHeader(
                            title: appointment == nil ? "New appointment" : "Edit appointment",
                            subtitle: "Only you can see this. Reminders stay on your phone.",
                            symbol: "calendar.badge.plus"
                        )

                        VStack(alignment: .leading, spacing: 16) {
                            fieldLabel("What is it?")
                            TextField("e.g. Midwife visit, dating scan", text: $title)
                                .padding(12)
                                .background(fieldBackground)
                                .accessibilityLabel("Appointment title")

                            fieldLabel("When?")
                            DatePicker(
                                "Date and time",
                                selection: $date,
                                displayedComponents: [.date, .hourAndMinute]
                            )
                            .labelsHidden()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityLabel("Appointment date and time")

                            fieldLabel("Where? (optional)")
                            TextField("Clinic, hospital, video call…", text: $location)
                                .padding(12)
                                .background(fieldBackground)
                                .accessibilityLabel("Location")

                            fieldLabel("Notes (optional)")
                            TextField("Anything to bring or remember…", text: $notes, axis: .vertical)
                                .lineLimit(3...6)
                                .padding(12)
                                .background(fieldBackground)
                                .accessibilityLabel("Notes")

                            Toggle(isOn: $reminderEnabled) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Remind me")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(GardenColor.inkMuted)
                                    Text(store.discreetNotifications
                                        ? "The day before, worded discreetly — no mention of pregnancy."
                                        : "The day before. Discreet wording is available in More.")
                                        .font(.caption)
                                        .foregroundStyle(GardenColor.inkMuted)
                                }
                            }
                            .tint(GardenColor.moss)
                            .frame(minHeight: 44)

                            if let reminderMessage {
                                Text(reminderMessage)
                                    .font(.subheadline)
                                    .foregroundStyle(.red)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .gardenCard()

                        Button {
                            save()
                        } label: {
                            Label("Save appointment", systemImage: "checkmark.circle.fill")
                        }
                        .buttonStyle(VerdantButtonStyle())
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .opacity(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.5 : 1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                }
            }
            .navigationTitle(appointment == nil ? "New appointment" : "Edit appointment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                if let appointment {
                    title = appointment.title
                    date = appointment.date
                    location = appointment.location
                    notes = appointment.notes
                    reminderEnabled = appointment.reminderEnabled
                }
            }
        }
    }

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

    private func save() {
        let saved = Appointment(
            id: appointment?.id ?? UUID(),
            date: date,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            location: location.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            reminderEnabled: reminderEnabled
        )
        if let index = store.appointments.firstIndex(where: { $0.id == saved.id }) {
            store.appointments[index] = saved
        } else {
            store.appointments.append(saved)
        }
        store.save()

        Task { @MainActor in
            if saved.reminderEnabled && !store.isPaused {
                let scheduled = await NotificationService.scheduleAppointmentReminder(
                    for: saved, discreet: store.discreetNotifications)
                if !scheduled && saved.date > Date() {
                    reminderMessage = "Saved. Reminders are off for Living Garden in iOS Settings, so no reminder could be set."
                    try? await Task.sleep(nanoseconds: 2_500_000_000)
                }
            } else {
                NotificationService.cancelAppointmentReminder(id: saved.id)
            }
            dismiss()
        }
    }
}
