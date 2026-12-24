import AppKit

// Usage: make-icon <output.iconset>
let out = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

func draw(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let t = NSAffineTransform()
    t.scale(by: CGFloat(px) / 1024)
    t.concat()
    func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> NSBezierPath {
        NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r)
    }
    NSGradient(starting: NSColor(srgbRed: 0.36, green: 0.42, blue: 0.95, alpha: 1),
               ending: NSColor(srgbRed: 0.20, green: 0.20, blue: 0.62, alpha: 1))!
        .draw(in: box(100, 100, 824, 824, 185), angle: -90)
    // A menu bar strip: chevron, then icons fading out as they hide.
    NSColor.white.setFill()
    box(180, 412, 664, 200, 60).fill()
    let ink = NSColor(srgbRed: 0.24, green: 0.26, blue: 0.72, alpha: 1)
    for (i, alpha) in [0.2, 0.45, 1].enumerated() {
        ink.withAlphaComponent(alpha).setFill()
        box(244 + CGFloat(i) * 136, 468, 88, 88, 24).fill()
    }
    let chevron = NSBezierPath()
    chevron.move(to: NSPoint(x: 764, y: 566))
    chevron.line(to: NSPoint(x: 710, y: 512))
    chevron.line(to: NSPoint(x: 764, y: 458))
    chevron.lineWidth = 30
    chevron.lineCapStyle = .round
    chevron.lineJoinStyle = .round
    ink.setStroke()
    chevron.stroke()
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}
for size in [16, 32, 128, 256, 512] {
    try draw(size).write(to: out.appendingPathComponent("icon_\(size)x\(size).png"))
    try draw(size * 2).write(to: out.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
}
