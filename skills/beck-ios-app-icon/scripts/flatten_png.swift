// Flatten a PNG onto a solid color and write it with NO alpha channel (App Store requirement).
// Usage: swift flatten_png.swift in.png out.png [hexColor]   (default #000000)
import AppKit

let a = CommandLine.arguments
guard a.count >= 3, let src = NSImage(contentsOf: URL(fileURLWithPath: a[1])),
      let cg = src.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    FileHandle.standardError.write("usage: flatten_png.swift in.png out.png [#RRGGBB]\n".data(using: .utf8)!)
    exit(2)
}
var hex = a.count > 3 ? a[3] : "#000000"
hex.removeAll { $0 == "#" }
let v = UInt32(hex, radix: 16) ?? 0
let (r, g, b) = (CGFloat((v >> 16) & 0xFF) / 255, CGFloat((v >> 8) & 0xFF) / 255, CGFloat(v & 0xFF) / 255)
let space = cg.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: cg.width, height: cg.height, bitsPerComponent: 8, bytesPerRow: 0,
                    space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
ctx.setFillColor(CGColor(colorSpace: space, components: [r, g, b, 1]) ?? CGColor(red: r, green: g, blue: b, alpha: 1))
ctx.fill(CGRect(x: 0, y: 0, width: cg.width, height: cg.height))
ctx.draw(cg, in: CGRect(x: 0, y: 0, width: cg.width, height: cg.height))
let out = NSBitmapImageRep(cgImage: ctx.makeImage()!)
try! out.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[2]))
print(a[2])
