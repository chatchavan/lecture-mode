import AppKit

/// Menu bar icon (design variant A): an iPhone-style switch whose knob carries
/// an "L". Drawn in a 30x18 design grid and returned as a template image, so
/// macOS tints it for light/dark menu bars.
enum ToggleIcon {
    static func image(on: Bool) -> NSImage {
        let height: CGFloat = 16
        let scale = height / 18
        let image = NSImage(size: NSSize(width: 30 * scale, height: height), flipped: true) { _ in
            let t = NSAffineTransform()
            t.scale(by: scale)
            t.concat()
            NSColor.black.set()
            let pill = NSBezierPath(roundedRect: NSRect(x: 1, y: 1, width: 28, height: 16), xRadius: 8, yRadius: 8)
            if on {
                pill.fill()
                // Punch the knob out of the filled track, then draw the L inside it.
                NSGraphicsContext.current?.compositingOperation = .clear
                NSBezierPath(ovalIn: circle(cx: 21, cy: 9, r: 6)).fill()
                NSGraphicsContext.current?.compositingOperation = .sourceOver
                letterL(x: 19.7).stroke()
            } else {
                pill.lineWidth = 1.5
                pill.stroke()
                let knob = NSBezierPath(ovalIn: circle(cx: 9, cy: 9, r: 5.25))
                knob.lineWidth = 1.5
                knob.stroke()
                letterL(x: 7.7).stroke()
            }
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = on ? "Lecture Mode on" : "Lecture Mode off"
        return image
    }

    private static func circle(cx: CGFloat, cy: CGFloat, r: CGFloat) -> NSRect {
        NSRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r)
    }

    /// An "L" 5 units tall and 3 wide whose stem starts at `x`.
    private static func letterL(x: CGFloat) -> NSBezierPath {
        let p = NSBezierPath()
        p.move(to: NSPoint(x: x, y: 6.4))
        p.line(to: NSPoint(x: x, y: 11.4))
        p.line(to: NSPoint(x: x + 3, y: 11.4))
        p.lineWidth = 1.4
        p.lineCapStyle = .round
        p.lineJoinStyle = .round
        return p
    }
}

extension ToggleIcon {
    /// Renders both states at 8x, black on white, for eyeballing the drawing.
    static func writePNGs(to dir: URL) {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for on in [false, true] {
            let icon = image(on: on)
            let size = NSSize(width: icon.size.width * 8, height: icon.size.height * 8)
            let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width), pixelsHigh: Int(size.height),
                                       bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                       colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
            NSColor.white.setFill()
            NSRect(origin: .zero, size: size).fill()
            icon.draw(in: NSRect(origin: .zero, size: size))
            NSGraphicsContext.restoreGraphicsState()
            try? rep.representation(using: .png, properties: [:])?
                .write(to: dir.appendingPathComponent(on ? "icon-on.png" : "icon-off.png"))
        }
    }
}
