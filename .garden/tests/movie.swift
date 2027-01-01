// Makes a recording for tests: a number that counts the seconds from 1, on a colour of its own. usage: movie.swift FILE.mov SECONDS [WIDTH]
import AVFoundation
import AppKit

let args = CommandLine.arguments
let url = URL(fileURLWithPath: args[1]), seconds = Int(args[2])!, width = args.count > 3 ? Int(args[3])! : 320, height = width * 3 / 4
try? FileManager.default.removeItem(at: url)
let writer = try AVAssetWriter(outputURL: url, fileType: url.pathExtension == "mp4" ? .mp4 : .mov)
let input = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height])
let frames = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB])
writer.add(input)
writer.startWriting()
writer.startSession(atSourceTime: .zero)
for n in 0..<seconds * 10 {
    while !input.isReadyForMoreMediaData { usleep(1000) }
    var made: CVPixelBuffer?
    CVPixelBufferCreate(nil, width, height, kCVPixelFormatType_32ARGB, nil, &made)
    let b = made!
    CVPixelBufferLockBaseAddress(b, [])
    let c = CGContext(data: CVPixelBufferGetBaseAddress(b), width: width, height: height, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(b),
                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue)!
    NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
    NSColor(hue: CGFloat(n / 10) / CGFloat(seconds), saturation: 0.4, brightness: 1, alpha: 1).setFill()
    NSRect(x: 0, y: 0, width: width, height: height).fill()
    ("SECOND \(n / 10 + 1)" as NSString).draw(at: NSPoint(x: width / 8, y: height / 3), withAttributes: [.font: NSFont.boldSystemFont(ofSize: CGFloat(width) / 8)])
    CVPixelBufferUnlockBaseAddress(b, [])
    frames.append(b, withPresentationTime: CMTime(value: CMTimeValue(n), timescale: 10))
}
input.markAsFinished()
let done = DispatchSemaphore(value: 0)
writer.finishWriting { done.signal() }
done.wait()
