import SwiftUI

/// Timeline: a winding stone path from week 4 to week 40. Past stones are
/// filled, the current week is ringed, and tapping any stone opens that
/// week's preview — tree, size, development, body changes and tip — right
/// under the stone.
/// Named GardenTimelineView (not TimelineView) so it never shadows
/// SwiftUI's TimelineView schedule API used by the kick/contraction timers.
struct GardenTimelineView: View {
    @EnvironmentObject private var store: GardenStore
    @State private var selectedWeek: Int? = nil
    @State private var didScrollToCurrent: Bool = false

    private var currentWeek: Int? {
        guard let profile = store.profile else { return nil }
        let age = WeekEngine.gestationalAge(dueDate: profile.dueDate, on: Date(), calendar: Calendar.current)
        return age.weeks
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: GardenLayout.sectionSpacing) {
                    header
                    ForEach([1, 2, 3], id: \.self) { trimester in
                        trimesterSection(trimester)
                    }
                    footer
                }
                .padding(GardenLayout.pagePadding)
            }
            .onAppear {
                guard !didScrollToCurrent, let current = currentWeek, (4...40).contains(current) else { return }
                didScrollToCurrent = true
                // Jump (no animation) so the first frame already shows
                // where you are on the path.
                proxy.scrollTo(current, anchor: .center)
            }
        }
        .gardenBackground()
        .navigationTitle("Timeline")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("The stone path")
                .font(GardenFont.title)
                .foregroundStyle(GardenColor.ink)
            Text("Every stone is a week, from the first sprout to full gold. Tap a stone to look ahead — or back.")
                .font(GardenFont.body)
                .foregroundStyle(GardenColor.inkMuted)
            if let current = currentWeek, (4...40).contains(current) {
                GardenChip(text: "You are at week \(current)", systemImage: "mappin.and.ellipse")
                    .padding(.top, 2)
            }
        }
    }

    private var footer: some View {
        Text("Week-by-week notes are general information. Your baby grows at their own pace, and your clinician's measurements matter more than any comparison here.")
            .font(.footnote)
            .foregroundStyle(GardenColor.inkMuted)
    }

    // MARK: - Trimester sections

    private func weeks(forTrimester trimester: Int) -> [Int] {
        switch trimester {
        case 1: return Array(4...13)
        case 2: return Array(14...27)
        default: return Array(28...40)
        }
    }

    private func trimesterSection(_ trimester: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Image(systemName: trimester == 1 ? "leaf" : trimester == 2 ? "sun.max.fill" : "tree.fill")
                    .foregroundStyle(GardenColor.moss)
                    .accessibilityHidden(true)
                Text(trimesterTitle(trimester))
                    .font(GardenFont.headline)
                    .foregroundStyle(GardenColor.ink)
                Text(TreeScene.seasonName(week: weeks(forTrimester: trimester).first ?? 4))
                    .font(.subheadline)
                    .foregroundStyle(GardenColor.inkMuted)
                Spacer()
            }
            .padding(.vertical, 8)
            .accessibilityAddTraits(.isHeader)

            ForEach(weeks(forTrimester: trimester), id: \.self) { week in
                stoneRow(week: week)
                    .id(week)
            }
        }
    }

    private func trimesterTitle(_ trimester: Int) -> String {
        switch trimester {
        case 1: return "First trimester"
        case 2: return "Second trimester"
        default: return "Third trimester"
        }
    }

    // MARK: - Stones

    /// Horizontal winding offset for the path, alternating like stepping
    /// stones across a garden.
    private func stoneOffset(week: Int) -> CGFloat {
        let pattern: [CGFloat] = [0, 34, 52, 34, 0, -34, -52, -34]
        return pattern[(week - 4) % pattern.count]
    }

    private func stoneRow(week: Int) -> some View {
        let isCurrent = currentWeek == week
        let isPast = (currentWeek ?? 0) > week
        let isSelected = selectedWeek == week
        let info = WeekContent.info(week: week)

        return VStack(spacing: 10) {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    selectedWeek = isSelected ? nil : week
                }
            } label: {
                HStack(spacing: 14) {
                    stone(week: week, isCurrent: isCurrent, isPast: isPast, isSelected: isSelected)
                        .offset(x: stoneOffset(week: week))
                        .frame(width: 150)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) {
                            Text("Week \(week)")
                                .font(GardenFont.headline)
                                .monospacedDigit()
                                .foregroundStyle(GardenColor.ink)
                            if isCurrent {
                                GardenChip(text: "You are here", tint: GardenColor.clay)
                            }
                            if let milestone = milestoneLabel(week: week) {
                                GardenChip(text: milestone, systemImage: "star.fill", tint: GardenColor.gold)
                            }
                        }
                        Text(info.sizeComparison)
                            .font(.subheadline)
                            .foregroundStyle(GardenColor.inkMuted)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: isSelected ? "chevron.up" : "chevron.down")
                        .foregroundStyle(GardenColor.inkMuted)
                        .accessibilityHidden(true)
                }
                .padding(.vertical, 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Week \(week)\(isCurrent ? ", current week" : ""). \(info.sizeComparison)")
            .accessibilityHint(isSelected ? "Hides this week's preview." : "Shows this week's preview.")
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)

            if isSelected {
                weekPreview(info: info)
                    .transition(.opacity)
            }
        }
    }

    private func stone(week: Int, isCurrent: Bool, isPast: Bool, isSelected: Bool) -> some View {
        ZStack {
            // Connector stub suggesting the path between stones.
            Capsule()
                .fill(GardenColor.sage.opacity(0.45))
                .frame(width: 5, height: 46)
            Ellipse()
                .fill(stoneFill(isCurrent: isCurrent, isPast: isPast, isSelected: isSelected))
                .frame(width: isCurrent ? 58 : 50, height: isCurrent ? 44 : 38)
                .overlay(
                    Ellipse().stroke(
                        isCurrent ? GardenColor.clay : GardenColor.border,
                        lineWidth: isCurrent ? 2.5 : 1
                    )
                )
                .shadow(color: GardenColor.ink.opacity(0.10), radius: 4, x: 0, y: 2)
            Text("\(week)")
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(isPast || isCurrent ? Color.white : GardenColor.inkMuted)
        }
        .accessibilityHidden(true)
    }

    private func stoneFill(isCurrent: Bool, isPast: Bool, isSelected: Bool) -> Color {
        if isCurrent { return GardenColor.moss }
        if isPast { return GardenColor.sage }
        if isSelected { return GardenColor.gold.opacity(0.55) }
        return GardenColor.surfaceMuted
    }

    private func milestoneLabel(week: Int) -> String? {
        switch week {
        case 12: return "End of first trimester"
        case 20: return "Halfway"
        case 28: return "Third trimester begins"
        case 37: return "Early term"
        case 40: return "Due date week"
        default: return nil
        }
    }

    // MARK: - Preview

    private func weekPreview(info: WeekInfo) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            TreeView(week: info.week, showsPreviewControls: false)
            Label(info.sizeComparison, systemImage: "ruler")
                .font(GardenFont.headline)
                .foregroundStyle(GardenColor.moss)
            previewBlock(title: "Baby", systemImage: "leaf.fill", text: info.babyDevelopment)
            previewBlock(title: "Your body", systemImage: "heart.fill", text: info.motherChanges)
            previewBlock(title: "A small tip", systemImage: "lightbulb.fill", text: info.tip)
            if !info.sourceName.isEmpty {
                Text("Source: \(info.sourceName) · Reviewed \(info.reviewDate) · General information only — your clinician knows your situation best.")
                    .font(.footnote)
                    .foregroundStyle(GardenColor.inkMuted)
            }
        }
        .gardenCard()
    }

    private func previewBlock(title: String, systemImage: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(GardenColor.ink)
            Text(text)
                .font(GardenFont.body)
                .foregroundStyle(GardenColor.ink)
        }
    }
}
