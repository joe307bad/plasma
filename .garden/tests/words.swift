// Prints the words in a picture, a line each, as a person would read them. usage: swift words.swift PICTURE
import AppKit
import Vision
guard let image = NSImage(contentsOfFile: CommandLine.arguments[1])?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { print("no picture"); exit(1) }
let ask = VNRecognizeTextRequest()
ask.recognitionLevel = .accurate
ask.usesLanguageCorrection = false
try VNImageRequestHandler(cgImage: image).perform([ask])
for line in ask.results ?? [] { if let words = line.topCandidates(1).first { print(words.string) } }
