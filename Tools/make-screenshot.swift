import AppKit
import SwiftUI

// Draws docs/screenshot.png: an illustration of the app with made-up example apps.
// Usage: swift Tools/make-screenshot.swift docs/screenshot.png

struct Example: Identifiable {
    let id: String // SF Symbol
    let color: Color
}
let shownApps = [Example(id: "cloud.sun.fill", color: .blue), Example(id: "timer", color: .orange)]
let hiddenApps = [
    Example(id: "music.note", color: .pink), Example(id: "doc.on.clipboard.fill", color: .indigo),
    Example(id: "lock.shield.fill", color: .green), Example(id: "bubble.left.fill", color: .purple),
    Example(id: "externaldrive.fill", color: .gray), Example(id: "paintbrush.fill", color: .teal),
]

struct MenuBar: View {
    let expanded: Bool
    var body: some View {
        HStack(spacing: 17) {
            Image(systemName: "apple.logo")
            Text("Finder").bold()
            Text("File")
            Text("Edit")
            Text("View")
            Spacer()
            if expanded { ForEach(hiddenApps) { Image(systemName: $0.id) } }
            Image(systemName: expanded ? "chevron.right" : "chevron.left")
                .fontWeight(.bold)
                .padding(.horizontal, 7).padding(.vertical, 4)
                .background(.white.opacity(0.25), in: Capsule())
            ForEach(shownApps) { Image(systemName: $0.id) }
            Image(systemName: "wifi")
            Image(systemName: "battery.75percent")
            Text("Mon Jan 1  9:41 AM")
        }
        .font(.system(size: 14, weight: .medium))
        .foregroundStyle(.white)
        .padding(.horizontal, 18)
        .frame(height: 38)
        .background(.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 11))
    }
}

struct Strip: View {
    let title: String, detail: String, apps: [Example]
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.system(size: 14, weight: .bold))
                Text(detail).font(.system(size: 12)).foregroundStyle(.white.opacity(0.6))
            }
            HStack(spacing: 16) {
                ForEach(apps) { app in
                    Image(systemName: app.id)
                        .font(.system(size: 13, weight: .semibold))
                        .frame(width: 27, height: 27)
                        .background(app.color.gradient, in: RoundedRectangle(cornerRadius: 7))
                }
                Spacer()
            }
            .padding(13)
            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(0.12)))
        }
    }
}

struct Settings: View {
    private func tab(_ title: String, _ symbol: String, selected: Bool) -> some View {
        VStack(spacing: 4) {
            Image(systemName: symbol).font(.system(size: 19))
            Text(title).font(.system(size: 11))
        }
        .foregroundStyle(selected ? Color(red: 0.35, green: 0.6, blue: 1) : .white.opacity(0.6))
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(.white.opacity(selected ? 0.08 : 0), in: RoundedRectangle(cornerRadius: 8))
    }
    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                ZStack {
                    HStack(spacing: 8) {
                        ForEach([Color.red, .yellow, .green], id: \.self) { Circle().fill($0).frame(width: 12, height: 12) }
                        Spacer()
                    }
                    Text("Menu Bar Items").font(.system(size: 13, weight: .bold))
                }
                HStack {
                    tab("Menu Bar Items", "menubar.rectangle", selected: true)
                    tab("General", "gearshape", selected: false)
                }
            }
            .padding(12)
            .background(.white.opacity(0.05))
            VStack(alignment: .leading, spacing: 18) {
                Text("Drag icons between the sections, or click one to move it.")
                    .font(.system(size: 13)).foregroundStyle(.white.opacity(0.6))
                Strip(title: "Shown", detail: "Always in the menu bar", apps: shownApps)
                Strip(title: "Hidden", detail: "Appear when you click the chevron", apps: hiddenApps)
            }
            .padding(24)
        }
        .foregroundStyle(.white)
        .frame(width: 540)
        .background(Color(white: 0.13))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.white.opacity(0.18)))
        .shadow(color: .black.opacity(0.4), radius: 24, y: 12)
    }
}

struct Poster: View {
    private func caption(_ text: String) -> some View {
        Text(text).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white.opacity(0.85))
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            caption("Tidy by default")
            MenuBar(expanded: false)
            caption("One click shows the rest").padding(.top, 12)
            MenuBar(expanded: true)
            Settings().frame(maxWidth: .infinity).padding(.top, 30)
        }
        .padding(44)
        .frame(width: 960)
        .background(LinearGradient(colors: [Color(red: 0.36, green: 0.42, blue: 0.95), Color(red: 0.45, green: 0.22, blue: 0.62)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .environment(\.colorScheme, .dark)
    }
}

MainActor.assumeIsolated {
    let renderer = ImageRenderer(content: Poster())
    renderer.scale = 2
    // Redraw in 8-bit sRGB; the renderer's 16-bit output makes a file many times larger.
    let image = renderer.cgImage!
    let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    let png = NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
    try! png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
}
