// How easy text is to read in a picture, as WCAG and Apple's guidelines count it: the contrast between what is behind it
// and its strokes. usage: contrast PICTURE < lines of "x y width height", in the picture's own points, from its top left,
// with the picture's width in points as the second argument. A line comes back for each: the ratio, the ink, the ground.
import AppKit
guard let image = NSImage(contentsOfFile: CommandLine.arguments[1])?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { print("no picture"); exit(1) }
let (w, h) = (image.width, image.height)
let scale = Double(w) / Double(CommandLine.arguments[2])!
var bytes = [UInt8](repeating: 0, count: w * h * 4)
let space = CGColorSpace(name: CGColorSpace.sRGB)!
CGContext(data: &bytes, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
func light(_ c: UInt32) -> Double {
    func part(_ v: UInt32) -> Double { let s = Double(v & 255) / 255; return s <= 0.04045 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4) }
    return 0.2126 * part(c >> 16) + 0.7152 * part(c >> 8) + 0.0722 * part(c)
}
func ratio(_ a: UInt32, _ b: UInt32) -> Double { let (x, y) = (light(a), light(b)); return (max(x, y) + 0.05) / (min(x, y) + 0.05) }
while let line = readLine() {
    let n = line.split(separator: " ").compactMap { Double($0) }
    var seen: [UInt32: Int] = [:]
    func part(_ from: Double, _ long: Double, _ most: Int) -> Range<Int> { let a = min(most, max(0, Int(from * scale))); return a..<max(a, min(most, Int((from + long) * scale))) }
    for y in part(n[1], n[3], h) { for x in part(n[0], n[2], w) {
        let i = (y * w + x) * 4
        seen[UInt32(bytes[i]) << 16 | UInt32(bytes[i + 1]) << 8 | UInt32(bytes[i + 2]), default: 0] += 1
    } }
    guard let ground = seen.max(by: { $0.value < $1.value })?.key else { print("0 none none"); continue }
    // The strongest colour that isn't a speck: the middle of the strokes, where nothing of the ground shines through.
    let inks = seen.filter { $0.key != ground }.map { (ratio($0.key, ground), $0.key, $0.value) }.sorted { $0.0 > $1.0 }
    var (left, ink) = (max(3, inks.reduce(0) { $0 + $1.2 } / 100), ground)
    for i in inks { ink = i.1; left -= i.2; if left <= 0 { break } }
    print(String(format: "%.2f %06x %06x", ratio(ink, ground), ink, ground))
}
