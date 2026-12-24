import AppKit

/// Hides the chosen apps' menu bar icons, and shows them again on request.
final class IconHider: ObservableObject {
    /// Chosen apps: bundle identifier → name (kept so apps that aren't running can be listed).
    @Published private(set) var chosen: [String: String]
    /// True while the chosen icons should be out of sight.
    @Published private(set) var isHiding = true
    @Published private(set) var error: String?
    /// Seconds before shown icons hide by themselves; 0 means only on click.
    @Published var rehideDelay = UserDefaults.standard.integer(forKey: "rehideDelay") {
        didSet {
            UserDefaults.standard.set(rehideDelay, forKey: "rehideDelay")
            scheduleRehide(after: rehideDelay)
        }
    }
    private var rehideTimer: Timer?

    private var active: MenuBarConcealment?
    private var attempt = 0
    /// macOS takes a list of apps to *allow*, so every app seen running is collected here.
    private var known: Set<String> = []
    private var menuBarPID: pid_t?
    private var observation: NSKeyValueObservation?
    private static let key = "hiddenApps"

    init() {
        chosen = UserDefaults.standard.dictionary(forKey: Self.key) as? [String: String] ?? [:]
        // KVO, because launch notifications aren't sent for menu-bar-only apps.
        observation = NSWorkspace.shared.observe(\.runningApplications, options: [.initial]) { [weak self] _, _ in
            DispatchQueue.main.async { self?.runningAppsChanged() }
        }
    }

    func isChosen(_ app: MenuBarApp) -> Bool { app.bundleIDs.contains { chosen[$0] != nil } }

    func setChosen(_ app: MenuBarApp, _ on: Bool) {
        var updated = chosen
        for id in app.bundleIDs { updated[id] = on ? app.name : nil }
        chosen = updated
        UserDefaults.standard.set(chosen, forKey: Self.key)
        apply()
    }

    func toggle() {
        isHiding.toggle()
        apply()
        scheduleRehide(after: rehideDelay)
    }

    private func scheduleRehide(after seconds: Int) {
        rehideTimer?.invalidate()
        guard seconds > 0, !isHiding, !chosen.isEmpty else { return }
        rehideTimer = .scheduledTimer(withTimeInterval: TimeInterval(seconds), repeats: false) { [weak self] _ in
            guard let self, !self.isHiding else { return }
            // Not while the pointer is up in the menu bar; look again shortly.
            if Self.pointerIsInMenuBar { self.scheduleRehide(after: 2) } else { self.toggle() }
        }
    }

    private static var pointerIsInMenuBar: Bool {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.contains {
            NSMouseInRect(mouse, $0.frame, false) && mouse.y >= $0.frame.maxY - max(NSStatusBar.system.thickness, $0.safeAreaInsets.top)
        }
    }

    private func runningAppsChanged() {
        let apps = NSWorkspace.shared.runningApplications
        let ids = Set(apps.compactMap(\.bundleIdentifier))
        let pid = apps.first { $0.bundleIdentifier == "com.apple.MenuBarAgent" }?.processIdentifier
        // A newly opened app would be hidden until it is allowed; a restarted menu bar forgets everything.
        let stale = !ids.subtracting(chosen.keys).isSubset(of: known) || pid != menuBarPID
        known.formUnion(ids)
        menuBarPID = pid
        if stale { apply() }
    }

    private func apply() {
        attempt += 1
        guard isHiding, !chosen.isEmpty else {
            active?.invalidate()
            active = nil
            error = nil
            return
        }
        let current = attempt, next = MenuBarConcealment()
        var allowed = known.subtracting(chosen.keys)
        if let own = Bundle.main.bundleIdentifier { allowed.insert(own) }

        let finish: (String?) -> Void = { [weak self] failure in
            guard let self, current == self.attempt else { return next.invalidate() }
            self.attempt += 1 // settled: ignore the timeout, or a late answer after it
            self.active?.invalidate()
            self.active = nil
            self.error = failure
            if failure == nil { self.active = next } else {
                next.invalidate()
                self.isHiding = false
            }
        }
        var answered = false
        next.activate(allowing: allowed.sorted()) { failure in
            DispatchQueue.main.async { answered = true; finish(failure) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
            if !answered { finish("macOS didn’t respond to the request to hide icons.") }
        }
    }
}
