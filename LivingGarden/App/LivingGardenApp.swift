import SwiftUI

/// DEBUG screenshot routing: launch with `-screen <name>` (or
/// `-screen=<name>`) to load sample data and open straight on a screen.
/// Names: onboarding, today, timeline, log, tools, more, appointments,
/// questions, kick, contraction, export, settings, privacy, warnings, loss.
/// Sub-screens of Tools / More are selected by tab here and by the
/// `debugScreen` user default inside those tabs. An optional
/// `-theme day|night|auto` forces the theme for screenshots.
/// None of this exists in release builds.
enum DebugScreen: String {
    case onboarding, today, timeline, log, tools, more
    case appointments, questions, kick, contraction, export
    case settings, privacy, warnings, loss

    static var current: DebugScreen? {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        for (index, arg) in args.enumerated() {
            if arg == "-screen", index + 1 < args.count {
                return DebugScreen(rawValue: args[index + 1].lowercased())
            }
            if arg.hasPrefix("-screen=") {
                return DebugScreen(rawValue: String(arg.dropFirst("-screen=".count)).lowercased())
            }
        }
        return nil
        #else
        return nil
        #endif
    }

    static var forcedTheme: String? {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        for (index, arg) in args.enumerated() {
            if arg == "-theme", index + 1 < args.count {
                return args[index + 1].lowercased()
            }
            if arg.hasPrefix("-theme=") {
                return String(arg.dropFirst("-theme=".count)).lowercased()
            }
        }
        return nil
        #else
        return nil
        #endif
    }

    /// Tab index this screen lives on (Today 0, Timeline 1, Log 2,
    /// Tools 3, More 4). Onboarding is presented instead of the tabs.
    var tabIndex: Int {
        switch self {
        case .onboarding, .today: return 0
        case .timeline: return 1
        case .log: return 2
        case .tools, .appointments, .questions, .kick, .contraction: return 3
        case .more, .settings, .privacy, .warnings, .loss, .export: return 4
        }
    }
}

@main
struct LivingGardenApp: App {
    @StateObject private var store: GardenStore

    init() {
        let store = GardenStore()
        #if DEBUG
        if let screen = DebugScreen.current {
            // Let Tools / More open their matching sub-screen.
            UserDefaults.standard.set(screen.rawValue, forKey: "debugScreen")
            store.loadSampleData()
        } else {
            UserDefaults.standard.removeObject(forKey: "debugScreen")
        }
        if let theme = DebugScreen.forcedTheme {
            store.themeRaw = theme
        }
        #endif
        _store = StateObject(wrappedValue: store)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
        }
    }
}
