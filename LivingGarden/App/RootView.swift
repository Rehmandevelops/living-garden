import LocalAuthentication
import SwiftUI

/// App shell: theme (Auto / Day / Night), optional Face ID lock gate,
/// paused-tracking state, first-run onboarding, and the five plainly
/// labelled tabs — Today, Timeline, Log, Tools, More. Today / Timeline
/// get a NavigationStack here; Log / Tools / More embed their own.
struct RootView: View {
    @EnvironmentObject private var store: GardenStore
    @Environment(\.scenePhase) private var scenePhase

    @State private var selectedTab: Int = DebugScreen.current?.tabIndex ?? 0
    @State private var forcedOnboarding: Bool = DebugScreen.current == .onboarding
    @State private var isUnlocked: Bool = false
    @State private var showingTabsWhilePaused: Bool = false
    /// Bumped when the app becomes active so Auto theme re-evaluates
    /// day vs night after time has passed in the background.
    @State private var themeTick: Int = 0

    private var isDebugRouting: Bool { DebugScreen.current != nil }

    var body: some View {
        Group {
            if needsUnlock {
                LockGateView { isUnlocked = true }
            } else if needsOnboarding {
                NavigationStack {
                    OnboardingView(onComplete: { forcedOnboarding = false })
                }
            } else if store.isPaused && !showingTabsWhilePaused && !isDebugRouting {
                PausedView(
                    onResume: {
                        store.resumeTracking()
                        showingTabsWhilePaused = false
                    },
                    onOpenMore: {
                        selectedTab = 4
                        showingTabsWhilePaused = true
                    }
                )
            } else {
                tabShell
            }
        }
        .tint(GardenColor.moss)
        .preferredColorScheme(resolvedColorScheme)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                themeTick += 1
            }
            if newPhase == .background {
                // Re-lock and return to the gentle paused screen next time.
                isUnlocked = false
                showingTabsWhilePaused = false
            }
        }
        .onChange(of: store.faceIDEnabled) { _, enabled in
            // Turning the lock on while present shouldn't lock you out
            // mid-tap; it applies from the next backgrounding.
            if enabled {
                isUnlocked = true
            }
        }
    }

    private var needsUnlock: Bool {
        store.faceIDEnabled && !isUnlocked && !isDebugRouting
    }

    private var needsOnboarding: Bool {
        if forcedOnboarding { return true }
        // In DEBUG screenshot routing the requested tab wins even if
        // sample data somehow has no profile.
        if isDebugRouting { return false }
        return store.profile == nil
    }

    private var tabShell: some View {
        TabView(selection: $selectedTab) {
            NavigationStack { TodayView() }
                .tabItem { Label("Today", systemImage: "leaf.fill") }
                .tag(0)
            NavigationStack { GardenTimelineView() }
                .tabItem { Label("Timeline", systemImage: "point.3.connected.trianglepath.dotted") }
                .tag(1)
            NavigationStack { LogView() }
                .tabItem { Label("Log", systemImage: "square.and.pencil") }
                .tag(2)
            NavigationStack { ToolsView() }
                .tabItem { Label("Tools", systemImage: "wrench.and.screwdriver.fill") }
                .tag(3)
            NavigationStack { MoreView() }
                .tabItem { Label("More", systemImage: "ellipsis.circle.fill") }
                .tag(4)
        }
    }

    /// Auto follows the clock (day 07:00-18:59, night otherwise); Day and
    /// Night pin the scheme. Accepts any capitalisation the store saves.
    private var resolvedColorScheme: ColorScheme? {
        _ = themeTick // re-evaluate when the app becomes active again
        let raw = store.themeRaw.lowercased()
        if raw.contains("night") || raw.contains("dark") {
            return .dark
        }
        if raw.contains("day") || raw.contains("light") {
            return .light
        }
        let hour = Calendar.current.component(.hour, from: Date())
        return (7..<19).contains(hour) ? .light : .dark
    }
}

// MARK: - Face ID lock gate

/// Shown on launch / return from background when Face ID lock is enabled.
/// Uses device-owner authentication, so the passcode is the fallback; if
/// the device has no passcode or biometrics at all, the gate opens rather
/// than locking the owner out of their own garden.
private struct LockGateView: View {
    let onUnlock: () -> Void

    @State private var isAuthenticating: Bool = false
    @State private var errorMessage: String? = nil
    @State private var didAttempt: Bool = false

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "tree.fill")
                .font(.system(size: 54))
                .foregroundStyle(GardenColor.moss)
                .accessibilityHidden(true)
            Text("Living Garden")
                .font(GardenFont.display)
                .foregroundStyle(GardenColor.ink)
            Text("Your garden is locked. Unlock with Face ID or your passcode to continue.")
                .font(GardenFont.body)
                .foregroundStyle(GardenColor.inkMuted)
                .multilineTextAlignment(.center)
            if let errorMessage {
                Text(errorMessage)
                    .font(.subheadline)
                    .foregroundStyle(GardenColor.clay)
                    .multilineTextAlignment(.center)
            }
            Button {
                authenticate()
            } label: {
                Label(isAuthenticating ? "Unlocking…" : "Unlock", systemImage: "faceid")
                    .font(GardenFont.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(GardenColor.moss)
            .controlSize(.large)
            .disabled(isAuthenticating)
            Spacer()
        }
        .padding(GardenLayout.pagePadding)
        .gardenBackground()
        .onAppear {
            guard !didAttempt else { return }
            didAttempt = true
            authenticate()
        }
    }

    private func authenticate() {
        guard !isAuthenticating else { return }
        let context = LAContext()
        context.localizedFallbackTitle = "Use passcode"
        var policyError: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &policyError) else {
            // No biometrics and no passcode on this device: nothing to
            // verify against, so don't lock the owner out.
            onUnlock()
            return
        }
        isAuthenticating = true
        errorMessage = nil
        context.evaluatePolicy(
            .deviceOwnerAuthentication,
            localizedReason: "Unlock your Living Garden"
        ) { success, _ in
            DispatchQueue.main.async {
                isAuthenticating = false
                if success {
                    onUnlock()
                } else {
                    errorMessage = "That didn't unlock. You can try again, or use your passcode."
                }
            }
        }
    }
}

// MARK: - Paused state

/// Shown instead of the tabs while tracking is paused — no week counts,
/// no countdowns, nothing that assumes how the pregnancy is going.
/// Resuming is one tap; More (export, settings, support, delete) stays
/// reachable without resuming.
private struct PausedView: View {
    let onResume: () -> Void
    let onOpenMore: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Image(systemName: "moon.zzz.fill")
                    .font(.largeTitle)
                    .foregroundStyle(GardenColor.moss)
                    .accessibilityHidden(true)
                Text("Tracking is paused")
                    .font(GardenFont.title)
                    .foregroundStyle(GardenColor.ink)
                Text("Your garden is resting. Nothing is being counted, and nothing will be sent. Your saved dates and logs are still here whenever you want them.")
                    .font(GardenFont.body)
                    .foregroundStyle(GardenColor.inkMuted)
                Text("Take all the time you need. If you need support, you'll find gentle options in More.")
                    .font(GardenFont.body)
                    .foregroundStyle(GardenColor.inkMuted)

                Button {
                    onResume()
                } label: {
                    Label("Resume tracking", systemImage: "leaf.fill")
                        .font(GardenFont.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .tint(GardenColor.moss)
                .controlSize(.large)

                Button {
                    onOpenMore()
                } label: {
                    Label("Open More — export, settings & support", systemImage: "ellipsis.circle")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.bordered)
                .tint(GardenColor.moss)
            }
            .padding(GardenLayout.pagePadding)
            .gardenCard()
            .padding(GardenLayout.pagePadding)
        }
        .gardenBackground()
    }
}
