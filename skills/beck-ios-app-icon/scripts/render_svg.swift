// Fallback SVG -> PNG renderer when resvg is not installed (macOS 14+, no installs).
// Usage: swift render_svg.swift in.svg out.png [size]
//   size: optional square output size in px; default = SVG's own size.
// Prefer resvg (`brew install resvg`): it supports more SVG filters than AppKit.
import AppKit

let args = CommandLine.arguments
guard args.count >= 3 else {
    FileHandle.standardError.write("usage: render_svg.swift in.svg out.png [size]\n".data(using: .utf8)!)
    exit(2)
}
guard let image = NSImage(contentsOf: URL(fileURLWithPath: args[1])) else {
    FileHandle.standardError.write("cannot load SVG \(args[1])\n".data(using: .utf8)!)
    exit(1)
}
let w = args.count > 3 ? Int(args[3])! : Int(image.size.width)
let h = args.count > 3 ? Int(args[3])! : Int(image.size.height)
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h,
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = NSSize(width: w, height: h)
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
image.draw(in: NSRect(x: 0, y: 0, width: w, height: h))
NSGraphicsContext.restoreGraphicsState()
let data = rep.representation(using: .png, properties: [:])!
try! data.write(to: URL(fileURLWithPath: args[2]))
print(args[2])
