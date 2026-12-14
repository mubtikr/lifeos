// icon_tool.swift — CoreGraphics image ops for the LifeOS icon pipeline.
// Build: swiftc -O icon_tool.swift -o icon_tool
// Usage:
//   icon_tool resize   <in.png> <out.png> <size>
//   icon_tool flatten  <in.png> <out.png> <size> <rrgghb>      // flatten alpha onto solid bg
//   icon_tool markonly <in.png> <out.png> <size>              // crop top mark region (wordmark removed)
//   icon_tool round    <in.png> <out.png> <size> [rrgghb]     // circle mask on solid bg
//   icon_tool padbg    <in.png> <out.png> <size> <rrgghb> [scalePct] // mark centered on solid bg
//   icon_tool pad      <in.png> <out.png> <size> [scalePct]  // mark centered on a TRANSPARENT canvas
//   icon_tool tint     <in.png> <out.png> <size> <rrgghb> [scalePct] // mark recolored, alpha kept
// Output bitmaps are EXACTLY <size>x<size> pixels (no Retina backing).
import AppKit
import Foundation

func argb(_ hex: String) -> (CGFloat, CGFloat, CGFloat) {
    let h = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
    let v = Int(h, radix: 16)!
    return (CGFloat((v >> 16) & 0xFF) / 255, CGFloat((v >> 8) & 0xFF) / 255, CGFloat(v & 0xFF) / 255)
}

let args = CommandLine.arguments
guard args.count >= 5 else { print("usage error"); exit(2) }
let op = args[1], inPath = args[2], outPath = args[3], size = CGFloat(Double(args[4])!)

// loadRep(path, raster) — PNGs pass through NSImage/tiff; SVGs are rasterized
// natively (vector -> exact pixels, true alpha) at raster×raster.
func loadRep(_ path: String, _ raster: Int) -> NSBitmapImageRep {
    if path.hasSuffix(".svg") {
        guard let img = NSImage(contentsOfFile: path) else { print("cannot read svg \(path)"); exit(1) }
        guard let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: raster, pixelsHigh: raster,
                                       bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                       colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { print("svg rep failed"); exit(1) }
        r.size = NSSize(width: raster, height: raster)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: r)
        img.draw(in: NSRect(x: 0, y: 0, width: raster, height: raster),
                 from: .zero, operation: .copy, fraction: 1.0)
        NSGraphicsContext.restoreGraphicsState()
        return r
    }
    guard let img = NSImage(contentsOfFile: path),
          let tiff = img.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff) else { print("cannot read \(path)"); exit(1) }
    return rep
}

let rep = loadRep(inPath, Int(max(size, 2048)))

// pixel-exact output context
guard let outRep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                                    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else {
    print("bitmap alloc failed"); exit(1)
}
outRep.size = NSSize(width: size, height: size)
NSGraphicsContext.saveGraphicsState()
guard let ctx = NSGraphicsContext(bitmapImageRep: outRep) else { print("ctx failed"); exit(1) }
NSGraphicsContext.current = ctx

let rect = NSRect(x: 0, y: 0, width: size, height: size)
switch op {
case "resize":
    rep.draw(in: rect, from: NSRect(x: 0, y: 0, width: CGFloat(rep.pixelsWide), height: CGFloat(rep.pixelsHigh)),
             operation: .sourceOver, fraction: 1.0, respectFlipped: false, hints: nil)

case "flatten":
    let (r, g, b) = argb(args[5])
    NSColor(srgbRed: r, green: g, blue: b, alpha: 1).setFill()
    rect.fill()
    rep.draw(in: rect, from: NSRect(x: 0, y: 0, width: CGFloat(rep.pixelsWide), height: CGFloat(rep.pixelsHigh)),
             operation: .sourceOver, fraction: 1.0, respectFlipped: false, hints: nil)

case "markonly":
    // keep the top portion of the artwork (mark + sparkle), drop the wordmark.
    // PNG rep srcRect origin is TOP-LEFT.
    let W = rep.pixelsWide, H = rep.pixelsHigh
    let cropH = Int(Double(H) * 0.68)
    let side = min(W, cropH)
    let x0 = (W - side) / 2
    rep.draw(in: rect,
             from: NSRect(x: CGFloat(x0), y: 0, width: CGFloat(side), height: CGFloat(side)),
             operation: .sourceOver, fraction: 1.0, respectFlipped: false, hints: nil)

case "round":
    let (r, g, b) = argb(args.count > 5 ? args[5] : "0E0E10")
    NSColor(srgbRed: r, green: g, blue: b, alpha: 1).setFill()
    rect.fill()
    NSBezierPath(ovalIn: rect).addClip()
    rep.draw(in: rect, from: NSRect(x: 0, y: 0, width: CGFloat(rep.pixelsWide), height: CGFloat(rep.pixelsHigh)),
             operation: .sourceOver, fraction: 1.0, respectFlipped: false, hints: nil)

case "padbg":
    let (r, g, b) = argb(args[5])
    NSColor(srgbRed: r, green: g, blue: b, alpha: 1).setFill()
    rect.fill()
    let pct = Double(args.count > 6 ? args[6] : "62")!
    let markSide = size * CGFloat(pct / 100.0)
    let inset = (size - markSide) / 2
    rep.draw(in: NSRect(x: inset, y: inset, width: markSide, height: markSide),
             from: NSRect(x: 0, y: 0, width: CGFloat(rep.pixelsWide), height: CGFloat(rep.pixelsHigh)),
             operation: .sourceOver, fraction: 1.0, respectFlipped: false, hints: nil)

case "pad":
    // Adaptive-icon FOREGROUND: the mark on a fully transparent canvas,
    // centered inside the ~50-60% safe zone — never a filled square (Doc 09
    // v3.7-3). Same geometry as padbg, minus the ground fill.
    let pct = Double(args.count > 5 ? args[5] : "55")!
    let markSide = size * CGFloat(pct / 100.0)
    let inset = (size - markSide) / 2
    rep.draw(in: NSRect(x: inset, y: inset, width: markSide, height: markSide),
             from: NSRect(x: 0, y: 0, width: CGFloat(rep.pixelsWide), height: CGFloat(rep.pixelsHigh)),
             operation: .sourceOver, fraction: 1.0, respectFlipped: false, hints: nil)

case "tint":
    // Themed-icon MONOCHROME layer: the mark recolored to one solid color with
    // its original alpha preserved (e.g. pure white), centered like `pad`.
    let (r, g, b) = argb(args[5])
    let pct = Double(args.count > 6 ? args[6] : "55")!
    let markSide = size * CGFloat(pct / 100.0)
    let inset = (size - markSide) / 2
    rep.draw(in: NSRect(x: inset, y: inset, width: markSide, height: markSide),
             from: NSRect(x: 0, y: 0, width: CGFloat(rep.pixelsWide), height: CGFloat(rep.pixelsHigh)),
             operation: .sourceOver, fraction: 1.0, respectFlipped: false, hints: nil)
    NSColor(srgbRed: r, green: g, blue: b, alpha: 1).setFill()
    rect.fill(using: .sourceAtop)

case "center":
    // crop to the alpha bounding box (with padding), re-center on a square canvas
    var minX = rep.pixelsWide, maxX = 0, minY = rep.pixelsHigh, maxY = 0
    for y in 0..<rep.pixelsHigh {
        for x in 0..<rep.pixelsWide {
            if let c = rep.colorAt(x: x, y: y), c.alphaComponent > 0.02 {
                if x < minX { minX = x }
                if x > maxX { maxX = x }
                if y < minY { minY = y }
                if y > maxY { maxY = y }
            }
        }
    }
    guard maxX > minX, maxY > minY else { print("no opaque pixels"); exit(1) }
    let pad = Int(Double(max(maxX - minX, maxY - minY)) * 0.04)
    var bx0 = max(0, minX - pad), by0 = max(0, minY - pad)
    var bx1 = min(rep.pixelsWide, maxX + pad), by1 = min(rep.pixelsHigh, maxY + pad)
    let bw = bx1 - bx0, bh = by1 - by0
    let side = max(bw, bh)
    bx0 = max(0, bx0 - (side - bw) / 2); by0 = max(0, by0 - (side - bh) / 2)
    bx1 = min(rep.pixelsWide, bx0 + side); by1 = min(rep.pixelsHigh, by0 + side)
    // convert top-left-origin bbox to the rep's draw coords (bottom-left origin)
    let dy0 = rep.pixelsHigh - by1
    rep.draw(in: rect,
             from: NSRect(x: CGFloat(bx0), y: CGFloat(dy0), width: CGFloat(side), height: CGFloat(side)),
             operation: .sourceOver, fraction: 1.0, respectFlipped: false, hints: nil)

default:
    print("unknown op \(op)"); exit(2)
}
NSGraphicsContext.restoreGraphicsState()

guard let png = outRep.representation(using: .png, properties: [:]) else { print("encode failed"); exit(1) }
try! png.write(to: URL(fileURLWithPath: outPath))
print("ok \(op) -> \(outPath) @\(Int(size))")
