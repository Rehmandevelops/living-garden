import SwiftUI

/// Today: greeting, week/day, countdown ring, the living tree, this week's
/// baby and body notes with their source, quick logging, the next
/// appointment, and a clearly signposted warning-signs card.
struct TodayView: View {
    @EnvironmentObject private var store: GardenStore
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var showingLog: Bool = false
    @State private var showingWarnings: Bool = false
    @State private var showingOnboarding: Bool = false

    private var calendar: Calendar { Calendar.current }

    var body: some View {
        Group {
            if let profile = store.profile {
                content(profile: profile)
            } else {
                setupPrompt
            }
        }
        .gardenBackground()
        .navigationTitle("Today")
        .sheet(isPresented: $showingLog) {
            // LogView embeds its own NavigationStack.
            LogView()
                .environmentObject(store)
                .overlay(alignment: .topLeading) {
                    Button("Done") { showingLog = false }
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(GardenColor.surface.opacity(0.9))
                        .clipShape(Capsule())
                        .padding(.leading, 12)
                        .padding(.top, 8)
                }
        }
        .sheet(isPresented: $showingWarnings) {
            NavigationStack {
                SafetyView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showingWarnings = false }
                        }
                    }
            }
            .environmentObject(store)
        }
        .sheet(isPresented: $showingOnboarding) {
            NavigationStack {
                OnboardingView(onComplete: { showingOnboarding = false })
            }
            .environmentObject(store)
        }
    }

    // MARK: - Main content

    private func content(profile: PregnancyProfile) -> some View {
        let age = WeekEngine.gestationalAge(dueDate: profile.dueDate, on: Date(), calendar: calendar)
        let contentWeek = min(max(age.weeks, 4), 40)
        let info = WeekContent.info(week: contentWeek)
        let remaining = WeekEngine.daysRemaining(dueDate: profile.dueDate, on: Date(), calendar: calendar)

        return ScrollView {
            VStack(alignment: .leading, spacing: GardenLayout.sectionSpacing) {
                greeting(profile: profile)
                weekHeader(age: age, remaining: remaining, dueDate: profile.dueDate)
                TreeView(week: contentWeek)
                    .gardenCard()
                babyCard(info: info, age: age)
                motherCard(info: info)
                sourceCard(info: info)
                quickLogCard
                nextAppointmentCard
                warningCard
            }
            .padding(GardenLayout.pagePadding)
        }
    }

    private func greeting(profile: PregnancyProfile) -> some View {
        let hour = calendar.component(.hour, from: Date())
        let salutation: String
        switch hour {
        case 5..<12: salutation = "Good morning"
        case 12..<18: salutation = "Good afternoon"
        default: salutation = "Good evening"
        }
        let name = profile.displayName.trimmingCharacters(in: .whitespaces)
        return VStack(alignment: .leading, spacing: 4) {
            Text(name.isEmpty ? salutation : "\(salutation), \(name)")
                .font(GardenFont.title)
                .foregroundStyle(GardenColor.ink)
            Text(Date().formatted(date: .complete, time: .omitted))
                .font(.subheadline)
                .foregroundStyle(GardenColor.inkMuted)
        }
        .accessibilityElement(children: .combine)
    }

    private func weekHeader(age: (weeks: Int, days: Int, totalDays: Int), remaining: Int, dueDate: Date) -> some View {
        let progress = min(max(Double(age.totalDays) / 280.0, 0), 1)
        let trimester = WeekEngine.trimester(weeks: max(age.weeks, 0))

        let ring = ZStack {
            Circle()
                .stroke(GardenColor.sage.opacity(0.35), lineWidth: 10)
            Circle()
                .trim(from: 0, to: CGFloat(progress))
                .stroke(GardenColor.moss, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("\(max(age.weeks, 0))")
                    .font(.system(.title, design: .rounded, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(GardenColor.ink)
                Text("weeks")
                    .font(.caption)
                    .foregroundStyle(GardenColor.inkMuted)
            }
        }
        .frame(width: 104, height: 104)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Week \(max(age.weeks, 0)) plus \(max(age.days, 0)) days. \(Int(progress * 100)) percent of the way to your due date.")

        let details = VStack(alignment: .leading, spacing: 6) {
            Text("Week \(max(age.weeks, 0)) + \(max(age.days, 0)) days")
                .font(GardenFont.headline)
                .monospacedDigit()
                .foregroundStyle(GardenColor.ink)
            GardenChip(
                text: trimester == 1 ? "First trimester" : trimester == 2 ? "Second trimester" : "Third trimester",
                systemImage: trimester == 1 ? "leaf" : trimester == 2 ? "sun.max" : "tree.fill"
            )
            Text(countdownText(remaining: remaining))
                .font(GardenFont.body)
                .foregroundStyle(GardenColor.ink)
            Text("Due \(dueDate.formatted(date: .long, time: .omitted))")
                .font(.subheadline)
                .foregroundStyle(GardenColor.inkMuted)
        }

        return Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 14) {
                    ring
                    details
                }
            } else {
                HStack(spacing: 18) {
                    ring
                    details
                    Spacer(minLength: 0)
                }
            }
        }
        .gardenCard()
    }

    private func countdownText(remaining: Int) -> String {
        switch remaining {
        case 0: return "Your due date is today."
        case 1: return "1 day to your due date."
        case 2...: return "\(remaining) days to your due date."
        case -1: return "1 day past your due date — babies often take their time."
        default: return "\(-remaining) days past your due date — babies often take their time."
        }
    }

    private func babyCard(info: WeekInfo, age: (weeks: Int, days: Int, totalDays: Int)) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            GardenSectionHeader(title: "Your baby this week", systemImage: "leaf.fill")
            Label(info.sizeComparison, systemImage: "ruler")
                .font(GardenFont.headline)
                .foregroundStyle(GardenColor.moss)
            Text(info.babyDevelopment)
                .font(GardenFont.body)
                .foregroundStyle(GardenColor.ink)
            if age.weeks < 4 {
                Text("Week-by-week notes begin at week 4; your tree is just sprouting.")
                    .font(.footnote)
                    .foregroundStyle(GardenColor.inkMuted)
            }
        }
        .gardenCard()
    }

    private func motherCard(info: WeekInfo) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            GardenSectionHeader(title: "Your body this week", systemImage: "heart.fill")
            Text(info.motherChanges)
                .font(GardenFont.body)
                .foregroundStyle(GardenColor.ink)
            Divider()
            Label(info.tip, systemImage: "lightbulb.fill")
                .font(GardenFont.body)
                .foregroundStyle(GardenColor.ink)
        }
        .gardenCard()
    }

    private func sourceCard(info: WeekInfo) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("General information only", systemImage: "stethoscope")
                .font(GardenFont.headline)
                .foregroundStyle(GardenColor.clay)
            Text("Week-by-week notes describe typical development and are not medical advice for you personally. If anything worries you, contact your clinician or midwife — you never need to wait for a scheduled visit.")
                .font(.subheadline)
                .foregroundStyle(GardenColor.ink)
            if let url = URL(string: info.sourceURL), !info.sourceName.isEmpty {
                Link(destination: url) {
                    Label("Source: \(info.sourceName) · Reviewed \(info.reviewDate)", systemImage: "link")
                        .font(.footnote.weight(.semibold))
                }
                .foregroundStyle(GardenColor.moss)
                .accessibilityHint("Opens the source in your browser.")
            } else if !info.sourceName.isEmpty {
                Text("Source: \(info.sourceName) · Reviewed \(info.reviewDate)")
                    .font(.footnote)
                    .foregroundStyle(GardenColor.inkMuted)
            }
        }
        .gardenCard()
    }

    // MARK: - Quick log

    private var quickLogCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            GardenSectionHeader(title: "Quick log", systemImage: "square.and.pencil")
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 120), spacing: 10)],
                spacing: 10
            ) {
                quickLogButton("Symptoms", systemImage: "bandage.fill")
                quickLogButton("Mood", systemImage: "face.smiling.fill")
                quickLogButton("Weight", systemImage: "scalemass.fill")
                quickLogButton("Note", systemImage: "note.text")
            }
        }
        .gardenCard()
    }

    private func quickLogButton(_ title: String, systemImage: String) -> some View {
        Button {
            showingLog = true
        } label: {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
        }
        .buttonStyle(.bordered)
        .tint(GardenColor.moss)
        .accessibilityHint("Opens your log.")
    }

    // MARK: - Appointment & warnings

    private var nextAppointment: Appointment? {
        store.appointments
            .filter { $0.date >= calendar.startOfDay(for: Date()) }
            .sorted { $0.date < $1.date }
            .first
    }

    @ViewBuilder
    private var nextAppointmentCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            GardenSectionHeader(title: "Next appointment", systemImage: "calendar.badge.clock")
            if let appointment = nextAppointment {
                Text(appointment.title.isEmpty ? "Appointment" : appointment.title)
                    .font(GardenFont.headline)
                    .foregroundStyle(GardenColor.ink)
                Label(
                    appointment.date.formatted(date: .complete, time: .shortened),
                    systemImage: "clock"
                )
                .font(GardenFont.body)
                .foregroundStyle(GardenColor.ink)
                if !appointment.location.isEmpty {
                    Label(appointment.location, systemImage: "mappin.and.ellipse")
                        .font(.subheadline)
                        .foregroundStyle(GardenColor.inkMuted)
                }
            } else {
                Text("Nothing scheduled yet. Add appointments and questions for your clinician in Tools.")
                    .font(GardenFont.body)
                    .foregroundStyle(GardenColor.inkMuted)
            }
        }
        .gardenCard()
    }

    private var warningCard: some View {
        Button {
            showingWarnings = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.title2)
                    .foregroundStyle(GardenColor.clay)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Warning signs — when to get help now")
                        .font(GardenFont.headline)
                        .foregroundStyle(GardenColor.ink)
                        .multilineTextAlignment(.leading)
                    Text("Bleeding, severe pain, reduced movements and more. Trust your instincts.")
                        .font(.subheadline)
                        .foregroundStyle(GardenColor.inkMuted)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .foregroundStyle(GardenColor.inkMuted)
                    .accessibilityHidden(true)
            }
            .gardenCard()
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the list of warning signs.")
    }

    // MARK: - No profile yet

    private var setupPrompt: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Image(systemName: "tree.fill")
                    .font(.largeTitle)
                    .foregroundStyle(GardenColor.moss)
                    .accessibilityHidden(true)
                Text("Your garden is waiting")
                    .font(GardenFont.title)
                    .foregroundStyle(GardenColor.ink)
                Text("Add your dates and your tree will start growing with your pregnancy.")
                    .font(GardenFont.body)
                    .foregroundStyle(GardenColor.inkMuted)
                Button {
                    showingOnboarding = true
                } label: {
                    Label("Set up my dates", systemImage: "leaf.fill")
                        .font(GardenFont.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .tint(GardenColor.moss)
                .controlSize(.large)
            }
            .padding(GardenLayout.pagePadding)
            .gardenCard()
            .padding(GardenLayout.pagePadding)
        }
    }
}

