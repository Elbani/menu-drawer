import AppKit
import ApplicationServices

/// One tile in Settings: an app together with any helper apps inside it.
struct MenuBarApp: Identifiable {
    let id: String
    let name: String
    let icon: NSImage
    var bundleIDs: Set<String>
    /// macOS only lets apps in an Applications folder stay visible while others are hidden.
    let canStayVisible: Bool
}

/// Finds apps to offer in the list. With Accessibility permission it's exactly those with a
/// menu bar icon; without it, macOS won't say, so it's every running app that might have one.
final class AppList: ObservableObject {
    @Published private(set) var apps: [MenuBarApp] = []
    @Published private(set) var isExact = false

    func refresh(chosen: [String: String]) {
        let exact = AXIsProcessTrusted()
        let running = NSWorkspace.shared.runningApplications.filter {
            $0.bundleIdentifier != nil && $0.processIdentifier != getpid() // asking about ourselves would deadlock
        }
        DispatchQueue.global(qos: .userInitiated).async {
            var found: [String: MenuBarApp] = [:]
            func add(_ bundleID: String, _ url: URL?, _ name: String?) {
                let outer = url.map(Self.outermostApp), key = outer?.path ?? bundleID
                if found[key] == nil {
                    // A helper takes its parent's name; an app on its own keeps the name it goes by.
                    let title = outer == url ? name : outer?.deletingPathExtension().lastPathComponent
                    found[key] = MenuBarApp(id: key, name: outer?.lastPathComponent == Self.weather ? "Weather" : title ?? bundleID,
                                            icon: Self.icon(outer), bundleIDs: [],
                                            canStayVisible: outer.map(Self.isInstalled) ?? true)
                }
                found[key]?.bundleIDs.insert(bundleID)
            }
            for app in running where exact ? Self.hasMenuBarIcon(app) : Self.mightHaveIcon(app) {
                add(app.bundleIdentifier!, app.bundleURL, app.localizedName)
            }
            for (id, name) in chosen where !found.values.contains(where: { $0.bundleIDs.contains(id) }) {
                let url = running.first { $0.bundleIdentifier == id }?.bundleURL
                    ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)
                add(id, url, name)
            }
            let sorted = found.values.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            DispatchQueue.main.async {
                self.apps = sorted
                self.isExact = exact
            }
        }
    }

    func requestAccess() {
        _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
    }

    private static let weather = "WeatherMenu.app"

    /// /Applications/Foo.app/Contents/…/Foo Helper.app → /Applications/Foo.app
    private static func outermostApp(_ url: URL) -> URL {
        let parts = url.pathComponents
        guard let i = parts.firstIndex(where: { $0.hasSuffix(".app") }), i < parts.count - 1 else { return url }
        return URL(fileURLWithPath: NSString.path(withComponents: Array(parts[...i])), isDirectory: true)
    }

    private static func isInstalled(_ url: URL) -> Bool {
        // Support apps in a Library folder aren't the user's to move, so they're not flagged either.
        ["/Applications/", "/System/", NSHomeDirectory() + "/Applications/"].contains { url.path.hasPrefix($0) }
            || url.path.contains("/Library/")
    }

    private static func icon(_ url: URL?) -> NSImage {
        url.map { NSWorkspace.shared.icon(forFile: $0.path) } ?? NSWorkspace.shared.icon(for: .applicationBundle)
    }

    private static func mightHaveIcon(_ app: NSRunningApplication) -> Bool {
        guard let url = app.bundleURL, url.pathExtension == "app" else { return false }
        if url.lastPathComponent == weather { return true }
        return app.activationPolicy != .prohibited && !url.path.hasPrefix("/System/")
            && !(app.bundleIdentifier!.hasPrefix("com.apple."))
    }

    private static func hasMenuBarIcon(_ app: NSRunningApplication) -> Bool {
        // Apple's own controls all belong to these and can't be hidden per app.
        if ["com.apple.MenuBarAgent", "com.apple.controlcenter"].contains(app.bundleIdentifier!) { return false }
        let element = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(element, 0.3)
        var bar: CFTypeRef?, children: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, "AXExtrasMenuBar" as CFString, &bar) == .success,
              let bar, CFGetTypeID(bar) == AXUIElementGetTypeID(),
              AXUIElementCopyAttributeValue(bar as! AXUIElement, kAXChildrenAttribute as CFString, &children) == .success
        else { return false }
        return (children as? [AXUIElement])?.isEmpty == false
    }
}
