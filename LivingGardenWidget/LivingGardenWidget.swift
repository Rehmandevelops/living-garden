import SwiftUI
import WidgetKit

// MARK: - Living Garden home-screen widget
//
// Shows the current week as a small drawn sprout (no emoji), the
// week/day count and the countdown to the due date.
//
// Data path: GardenStore mirrors the due date + pause flag into the
// App Group suite `group.com.example.livinggarden` (entitlements for
// both targets are declared in project.yml). Week maths reuses
// WeekEngine, which the widget target compiles directly, so widget
// and app always agree.
//
// Fallback: with no profile (fresh install, or an unsigned simulator
// build where the App Group container is unavailable) the widget
// shows a clearly labelled sample week instead of an error or a
// blank tile. When tracking is paused it goes quiet — no week, no
// countdown — matching the app's loss/pause behaviour.

private let appGroupSuiteName = "group.com.example.livinggarden"
private let dueDateKey = "widget.dueDate"
private let isPausedKey = "widget.isPaused"

struct GardenEntry: TimelineEntry {
    let date: Date
    let weeks: Int
    let days: Int
    let daysRemaining: Int
    let isSample: Bool
    let isPaused: Bool

    /// Fraction of the 40-week term elapsed, for the sprout's growth.
    var growth: Double {
        min(max(Double(weeks * 7 + days) / 280.0, 0), 1)
    }
}

struct GardenProvider: TimelineProvider {
    func placeholder(in context: Context) -> GardenEntry {
        sampleEntry(on: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (GardenEntry) -> Void) {
        completion(currentEntry(on: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<GardenEntry>) -> Void) {
        let now = Date()
        let entry = currentEntry(on: now)
        // Refresh at next midnight (the week rolls over then), with a
        // six-hour floor so a stale tile self-heals during the day.
        let calendar = Calendar.current
        let nextMidnight = calendar.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 0, second: 5),
            matchingPolicy: .nextTime
        ) ?? now.addingTimeInterval(6 * 60 * 60)
        let refresh = max(nextMidnight, now.addingTimeInterval(60 * 60))
        completion(Timeline(entries: [entry], policy: .after(refresh)))
    }

    private func currentEntry(on date: Date) -> GardenEntry {
        let suite = UserDefaults(suiteName: appGroupSuiteName)
        let paused = suite?.bool(forKey: isPausedKey) ?? false
        if paused {
            return GardenEntry(date: date, weeks: 0, days: 0, daysRemaining: 0, isSample: false, isPaused: true)
        }
        guard let timestamp = suite?.object(forKey: dueDateKey) as? Double else {
            return sampleEntry(on: date)
        }
        let dueDate = Date(timeIntervalSince1970: timestamp)
        let age = WeekEngine.gestationalAge(dueDate: dueDate, on: date)
        return GardenEntry(
            date: date,
            weeks: age.weeks,
            days: age.days,
            daysRemaining: WeekEngine.daysRemaining(dueDate: dueDate, on: date),
            isSample: false,
            isPaused: false
        )
    }

    /// Labelled sample (week 24) for first run / widget gallery.
    private func sampleEntry(on date: Date) -> GardenEntry {
        GardenEntry(date: date, weeks: 24, days: 3, daysRemaining: 109, isSample: true, isPaused: false)
    }
}

// MARK: - Drawn sprout (vector leaf, no emoji)

private struct SproutView: View {
    /// 0…1 — stem height and leaf size grow with the pregnancy.
    let growth: Double

    var body: some View {
        Canvas { context, size in
            let groundY = size.height * 0.92
            let stemHeight = size.height * (0.25 + 0.55 * growth)
            let base = CGPoint(x: size.width / 2, y: groundY)
            let tip = CGPoint(x: size.width / 2, y: groundY - stemHeight)

            // Soil line.
            var soil = Path()
            soil.move(to: CGPoint(x: size.width * 0.15, y: groundY))
            soil.addLine(to: CGPoint(x: size.width * 0.85, y: groundY))
            context.stroke(soil, with: .color(.brown.opacity(0.55)),
                           style: StrokeStyle(lineWidth: 2, lineCap: .round))

            // Stem, gently curved.
            var stem = Path()
            stem.move(to: base)
            stem.addQuadCurve(
                to: tip,
                control: CGPoint(x: base.x + size.width * 0.06, y: (base.y + tip.y) / 2)
            )
            context.stroke(stem, with: .color(.green),
                           style: StrokeStyle(lineWidth: 3, lineCap: .round))

            // Two leaves near the tip; size follows growth.
            let leafLength = size.width * (0.18 + 0.22 * growth)
            for side in [-1.0, 1.0] {
                let leafTip = CGPoint(
                    x: tip.x + side * leafLength,
                    y: tip.y - leafLength * 0.45
                )
                var leaf = Path()
                leaf.move(to: tip)
                leaf.addQuadCurve(
                    to: leafTip,
                    control: CGPoint(x: tip.x + side * leafLength * 0.25, y: tip.y - leafLength * 0.55)
                )
                leaf.addQuadCurve(
                    to: tip,
                    control: CGPoint(x: tip.x + side * leafLength * 0.75, y: tip.y + leafLength * 0.05)
                )
                context.fill(leaf, with: .color(.green.opacity(side < 0 ? 0.75 : 0.95)))
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Widget view

struct LivingGardenWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: GardenEntry

    var body: some View {
        Group {
            if entry.isPaused {
                pausedView
            } else if family == .systemMedium {
                mediumView
            } else {
                smallView
            }
        }
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [Color.green.opacity(0.14), Color.green.opacity(0.04)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    private var pausedView: some View {
        VStack(spacing: 6) {
            SproutView(growth: 0.15)
                .frame(width: 44, height: 44)
                .opacity(0.5)
            Text("Living Garden")
                .font(.headline)
            Text("Tracking is paused")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Living Garden. Tracking is paused.")
    }

    private var smallView: some View {
        VStack(spacing: 4) {
            SproutView(growth: entry.growth)
                .frame(width: 56, height: 56)
            Text("Week \(entry.weeks)")
                .font(.title3.bold())
            Text(countdownText)
                .font(.caption)
                .foregroundStyle(.secondary)
            if entry.isSample {
                Text("Sample")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
    }

    private var mediumView: some View {
        HStack(spacing: 16) {
            SproutView(growth: entry.growth)
                .frame(width: 84, height: 84)
            VStack(alignment: .leading, spacing: 4) {
                Text("Living Garden")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text("Week \(entry.weeks), day \(entry.days)")
                    .font(.title2.bold())
                Text(countdownText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if entry.isSample {
                    Text("Sample — open the app to set up your garden")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
    }

    private var countdownText: String {
        switch entry.daysRemaining {
        case 0: return "Due date is here"
        case 1: return "1 day to go"
        default: return "\(entry.daysRemaining) days to go"
        }
    }

    private var accessibilityText: String {
        let sample = entry.isSample ? "Sample. " : ""
        return "\(sample)Living Garden. Week \(entry.weeks), day \(entry.days). \(countdownText)."
    }
}

@main
struct LivingGardenWidget: Widget {
    let kind = "LivingGardenWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: GardenProvider()) { entry in
            LivingGardenWidgetView(entry: entry)
        }
        .configurationDisplayName("Living Garden")
        .description("Your current week and countdown, growing quietly on your home screen.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
