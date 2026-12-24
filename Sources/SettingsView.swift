import AppKit
import ServiceManagement
import SwiftUI

/// Settings window with toolbar tabs, reopening on the tab used last.
final class SettingsTabs: NSTabViewController {
    private static let key = "settingsTab"

    init(hider: IconHider, list: AppList) {
        super.init(nibName: nil, bundle: nil)
        tabStyle = .toolbar
        add("Menu Bar Items", "menubar.rectangle", ItemsPane(hider: hider, list: list))
        add("General", "gearshape", GeneralPane(hider: hider))
        let last = UserDefaults.standard.integer(forKey: Self.key)
        if tabViewItems.indices.contains(last) { selectedTabViewItemIndex = last }
    }
    required init?(coder: NSCoder) { fatalError("not used") }

    private func add<V: View>(_ title: String, _ symbol: String, _ view: V) {
        let host = NSHostingController(rootView: view)
        host.sizingOptions = .preferredContentSize
        host.title = title // becomes the window title
        let tab = NSTabViewItem(viewController: host)
        tab.label = title
        tab.image = NSImage(systemSymbolName: symbol, accessibilityDescription: title)
        addTabViewItem(tab)
    }

    override func tabView(_ tabView: NSTabView, didSelect item: NSTabViewItem?) {
        super.tabView(tabView, didSelect: item)
        if isViewLoaded, view.window != nil {
            UserDefaults.standard.set(selectedTabViewItemIndex, forKey: Self.key)
        }
    }
}

private struct ItemsPane: View {
    @ObservedObject var hider: IconHider
    @ObservedObject var list: AppList

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Drag icons between the sections, or click one to move it.")
                .foregroundStyle(.secondary)
            section("Shown", "Always in the menu bar", hidden: false)
            section("Hidden", "Appear when you click the chevron", hidden: true)
            if !misplaced.isEmpty {
                Label {
                    Text("\(misplaced.formatted()) will be hidden too. macOS can only keep apps visible if they’re in the Applications folder. Move it there, then quit and reopen it.")
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.yellow)
                }
                .font(.callout)
            }
            if let error = hider.error {
                Label("Icons couldn’t be hidden. \(error)", systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !list.isExact {
                HStack(spacing: 12) {
                    Image(systemName: "accessibility").font(.title2).foregroundStyle(.secondary)
                    Text("All running apps are listed. Allow Accessibility to see only the ones with a menu bar icon.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Button("Allow…") { list.requestAccess() }
                }
            }
        }
        .padding(24)
        .frame(width: 560)
    }

    /// Apps set to Shown that macOS will hide anyway.
    private var misplaced: [String] {
        hider.chosen.isEmpty ? [] : list.apps.filter { !$0.canStayVisible && !hider.isChosen($0) }.map(\.name)
    }

    private func section(_ title: String, _ detail: String, hidden: Bool) -> some View {
        ItemSection(title: title, detail: detail,
                    apps: list.apps.filter { hider.isChosen($0) == hidden },
                    emptyText: hidden ? "Drag icons here to hide them" : "Every icon is hidden") { id in
            guard let app = list.apps.first(where: { $0.id == id }) else { return }
            withAnimation(.snappy) { hider.setChosen(app, hidden) }
        } move: { app in
            withAnimation(.snappy) { hider.setChosen(app, !hidden) }
        }
    }
}

/// One menu-bar-like strip of icons.
private struct ItemSection: View {
    let title: String
    let detail: String
    let apps: [MenuBarApp]
    let emptyText: String
    let drop: (String) -> Void
    let move: (MenuBarApp) -> Void
    @State private var hovered: String?
    @State private var targeted = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.headline)
                Text(apps.first { $0.id == hovered }?.name ?? detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 36), spacing: 4)], alignment: .leading, spacing: 4) {
                ForEach(apps) { app in
                    Button { move(app) } label: {
                        Image(nsImage: app.icon).resizable().frame(width: 24, height: 24)
                            .frame(width: 36, height: 34)
                            .background(.primary.opacity(hovered == app.id ? 0.12 : 0), in: RoundedRectangle(cornerRadius: 8))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .draggable(app.id) { Image(nsImage: app.icon).resizable().frame(width: 24, height: 24) }
                    .onHover { inside in
                        if inside { hovered = app.id } else if hovered == app.id { hovered = nil }
                    }
                    .help(app.name)
                    .accessibilityLabel("\(app.name), \(title)")
                }
            }
            .padding(8)
            .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
            .overlay { if apps.isEmpty { Text(emptyText).font(.callout).foregroundStyle(.secondary) } }
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(targeted ? Color.accentColor : .primary.opacity(0.1), lineWidth: targeted ? 2 : 1)
            }
            .contentShape(Rectangle())
            .dropDestination(for: String.self) { ids, _ in
                ids.forEach(drop)
                return !ids.isEmpty
            } isTargeted: { targeted = $0 }
        }
    }
}

private struct GeneralPane: View {
    @ObservedObject var hider: IconHider
    @State private var openAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        Form {
            Toggle("Open at login", isOn: Binding(get: { openAtLogin }, set: { on in
                try? on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                openAtLogin = SMAppService.mainApp.status == .enabled
            }))
            Picker("Hide icons again", selection: $hider.rehideDelay) {
                Text("When I click the chevron").tag(0)
                Divider()
                ForEach([5, 15, 30, 60], id: \.self) { Text("After \($0) seconds").tag($0) }
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .fixedSize(horizontal: false, vertical: true)
        .frame(width: 560)
    }
}
