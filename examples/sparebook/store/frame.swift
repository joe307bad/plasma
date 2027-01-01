// A window's picture in the middle of a plain background, as big as a store asks: frame IN.png OUT.png WIDTH HEIGHT
import AppKit
let a = CommandLine.arguments
guard a.count == 5, let w = Int(a[3]), let h = Int(a[4]), let data = NSData(contentsOfFile: a[1]), let window = NSBitmapImageRep(data: data as Data)?.cgImage,
      let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { print("frame: can't"); exit(1) }
let colors = [CGColor(srgbRed: 0.80, green: 0.87, blue: 0.96, alpha: 1), CGColor(srgbRed: 0.62, green: 0.74, blue: 0.90, alpha: 1)] as CFArray
c.drawLinearGradient(CGGradient(colorsSpace: nil, colors: colors, locations: [0, 1])!, start: CGPoint(x: 0, y: h), end: .zero, options: [])
// As big as the picture of it is, or smaller if it doesn't fit.
let scale = min(1, 0.9 * min(Double(w) / Double(window.width), Double(h) / Double(window.height)))
let size = CGSize(width: Double(window.width) * scale, height: Double(window.height) * scale)
c.interpolationQuality = .high
c.setShadow(offset: CGSize(width: 0, height: -24), blur: 60, color: CGColor(gray: 0, alpha: 0.35))
c.draw(window, in: CGRect(x: (Double(w) - size.width) / 2, y: (Double(h) - size.height) / 2, width: size.width, height: size.height))
let out = NSBitmapImageRep(cgImage: c.makeImage()!)
try! out.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[2]))
