import AppKit
import Combine
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let hider = IconHider()
    private let list = AppList()
    private var item: NSStatusItem!
    private var settings: NSWindow?
    private var updates: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Start near Apple's icons: a new item otherwise lands far left, in macOS's own « overflow.
        let name = "MenuDrawer", key = "NSStatusItem Preferred Position \(name)"
        if UserDefaults.standard.object(forKey: key) == nil { UserDefaults.standard.set(300, forKey: key) }
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.autosaveName = name
        item.button?.target = self
        item.button?.action = #selector(clicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        updates = hider.$isHiding.sink { [weak self] in self?.updateIcon(hiding: $0) }
        if hider.chosen.isEmpty { showSettings() }
    }

    private func updateIcon(hiding: Bool) {
        let label = hiding ? "Show hidden icons" : "Hide icons"
        item.button?.image = NSImage(systemSymbolName: hiding ? "chevron.left" : "chevron.right", accessibilityDescription: label)?
            .withSymbolConfiguration(.init(pointSize: 13, weight: .semibold))
        item.button?.toolTip = label
    }

    @objc private func clicked() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            let menu = NSMenu()
            if !hider.chosen.isEmpty {
                menu.addItem(withTitle: hider.isHiding ? "Show Hidden Icons" : "Hide Icons",
                             action: #selector(toggle), keyEquivalent: "").target = self
                menu.addItem(.separator())
            }
            menu.addItem(withTitle: "Settings…", action: #selector(showSettings), keyEquivalent: ",").target = self
            menu.addItem(.separator())
            menu.addItem(withTitle: "Quit Menu Drawer", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
            item.menu = menu
            item.button?.performClick(nil)
            item.menu = nil
        } else if hider.chosen.isEmpty {
            showSettings()
        } else {
            hider.toggle()
        }
    }

    @objc private func toggle() { hider.toggle() }

    /// Opening the app again from Finder or Spotlight.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showSettings()
        return false
    }

    /// menudrawer://toggle, for Shortcuts and scripts.
    func application(_ application: NSApplication, open urls: [URL]) {
        if urls.contains(where: { $0.host == "toggle" }) { hider.toggle() }
    }

    @objc private func showSettings() {
        if settings == nil {
            let window = NSWindow(contentViewController: SettingsTabs(hider: hider, list: list))
            window.toolbarStyle = .preference
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            settings = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settings?.makeKeyAndOrderFront(nil)
    }

    func windowDidBecomeKey(_ notification: Notification) { list.refresh(chosen: hider.chosen) }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
