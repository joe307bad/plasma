// Draws Sparebook's icon: an open book with a house on one page and a list with ticks on the other.
// usage: swift icon.swift OUT.png
import AppKit
let n = 1024.0
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
func ink(_ r: Double, _ g: Double, _ b: Double) -> NSColor { NSColor(srgbRed: r, green: g, blue: b, alpha: 1) }
NSGradient(starting: ink(0.16, 0.62, 0.56), ending: ink(0.05, 0.36, 0.42))!.draw(in: NSRect(x: 0, y: 0, width: n, height: n), angle: -90)
func page(_ side: Double) -> NSBezierPath { // side -1 is the left page, 1 the right
    let c = 512.0, p = NSBezierPath()
    p.move(to: NSPoint(x: c, y: 268))
    p.curve(to: NSPoint(x: c + side * 332, y: 300), controlPoint1: NSPoint(x: c + side * 90, y: 340), controlPoint2: NSPoint(x: c + side * 230, y: 330))
    p.line(to: NSPoint(x: c + side * 332, y: 730))
    p.curve(to: NSPoint(x: c, y: 698), controlPoint1: NSPoint(x: c + side * 230, y: 760), controlPoint2: NSPoint(x: c + side * 90, y: 770))
    p.close(); return p
}
ink(1, 1, 1).setFill(); page(-1).fill()
ink(0.90, 0.96, 0.95).setFill(); page(1).fill()
let deep = ink(0.06, 0.42, 0.46)
deep.setFill(); deep.setStroke()
let house = NSBezierPath()
for (i, q) in [(236.0, 540.0), (346.0, 640.0), (456.0, 540.0), (424.0, 540.0), (424.0, 412.0), (268.0, 412.0), (268.0, 540.0)].enumerated() { i == 0 ? house.move(to: NSPoint(x: q.0, y: q.1)) : house.line(to: NSPoint(x: q.0, y: q.1)) }
house.close(); house.lineJoinStyle = .round; house.lineWidth = 18; house.fill(); house.stroke()
ink(1, 1, 1).setFill(); NSBezierPath(roundedRect: NSRect(x: 320, y: 412, width: 52, height: 78), xRadius: 8, yRadius: 8).fill()
for (i, y) in [610.0, 510.0, 410.0].enumerated() {
    let tick = NSBezierPath(); tick.lineWidth = 22; tick.lineCapStyle = .round; tick.lineJoinStyle = .round
    (i == 2 ? ink(0.93, 0.55, 0.16) : deep).setStroke()
    if i == 2 { tick.appendOval(in: NSRect(x: 574, y: y - 20, width: 40, height: 40)) } else { tick.move(to: NSPoint(x: 568, y: y)); tick.line(to: NSPoint(x: 588, y: y - 20)); tick.line(to: NSPoint(x: 622, y: y + 24)) }
    tick.stroke()
    deep.setStroke()
    let l = NSBezierPath(); l.lineWidth = 24; l.lineCapStyle = .round; l.move(to: NSPoint(x: 674, y: y)); l.line(to: NSPoint(x: i == 1 ? 752 : 786, y: y)); l.stroke()
}
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
