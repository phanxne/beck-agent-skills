// Join pictures side by side, or lay out frames of a recording.
//   swift -suppress-warnings sheet.swift OUT.png a.png b.png ...
//   swift -suppress-warnings sheet.swift OUT.png clip.mov FROM TO COUNT      (seconds, seconds, frames)
import AppKit
import AVFoundation

func fail(_ text: String) -> Never {
    FileHandle.standardError.write(Data((text + "\n").utf8))
    exit(1)
}

let args = Array(CommandLine.arguments.dropFirst())
guard args.count >= 2 else { fail("Usage: sheet.swift OUT.png a.png b.png ... | OUT.png clip.mov FROM TO COUNT") }

var images: [CGImage] = []
if ["mov", "mp4"].contains((args[1] as NSString).pathExtension.lowercased()) {
    guard args.count == 5, let from = Double(args[2]), let to = Double(args[3]), let count = Int(args[4]), count > 1
    else { fail("A recording needs FROM TO COUNT") }
    let clip = AVURLAsset(url: URL(fileURLWithPath: args[1]))
    let length = clip.duration.seconds
    guard length > 0, from >= 0, from < to, from < length
    else { fail("Cannot take \(from) to \(to): the recording is \(String(format: "%.2f", length)) seconds long") }
    let end = min(to, length - 0.05)
    if end < to { print(String(format: "The recording is %.2f seconds long, stopping there", length)) }
    let maker = AVAssetImageGenerator(asset: clip)
    maker.requestedTimeToleranceBefore = .zero
    maker.requestedTimeToleranceAfter = .zero
    for i in 0..<count {
        let t = from + (end - from) * Double(i) / Double(count - 1)
        guard let frame = try? maker.copyCGImage(at: CMTime(seconds: t, preferredTimescale: 600), actualTime: nil)
        else { fail("No frame at \(t) seconds") }
        images.append(frame)
    }
} else {
    for path in args.dropFirst() {
        guard let image = NSImage(contentsOfFile: path)?.cgImage(forProposedRect: nil, context: nil, hints: nil)
        else { fail("Cannot read \(path)") }
        images.append(image)
    }
}

// Small enough to look at in one go, large enough to read.
let gap = 24.0
let ratios = images.map { Double($0.width) / Double($0.height) }
let height = min(1300, (2400 - gap * Double(images.count - 1)) / ratios.reduce(0, +))
let width = ratios.reduce(0, +) * height + gap * Double(images.count - 1)
guard let context = CGContext(data: nil, width: Int(width), height: Int(height), bitsPerComponent: 8, bytesPerRow: 0,
                              space: CGColorSpace(name: CGColorSpace.sRGB)!,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { fail("No canvas") }
context.interpolationQuality = .high
context.setFillColor(.white)
context.fill(CGRect(x: 0, y: 0, width: width, height: height))
var x = 0.0
for (image, ratio) in zip(images, ratios) {
    context.draw(image, in: CGRect(x: x, y: 0, width: ratio * height, height: height))
    x += ratio * height + gap
}
guard let result = context.makeImage(),
      let png = NSBitmapImageRep(cgImage: result).representation(using: .png, properties: [:]),
      (try? png.write(to: URL(fileURLWithPath: args[0]))) != nil else { fail("Cannot write \(args[0])") }
print(args[0])
