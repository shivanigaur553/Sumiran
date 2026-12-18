//
//  FigureMasks.swift
//  Sumiran
//  Owner: Drashya · Pustika
//
//  MaskGrid (where writing may go in a figure) and ColorRegionMap (the colour of each area a name lands in).
//

import SwiftUI
import UIKit

// MARK: - Mask: where the writing is allowed to go

struct MaskGrid {
    static let size = 160
    static var empty: MaskGrid { MaskGrid(ink: [Bool](repeating: false, count: size * size)) }
    let ink: [Bool]   // row-major, true where text may be written

    func inside(_ x: CGFloat, _ y: CGFloat) -> Bool {
        let n = MaskGrid.size
        let ix = Int(x * CGFloat(n))
        let iy = Int(y * CGFloat(n))
        guard ix >= 0, ix < n, iy >= 0, iy < n else { return false }
        return ink[iy * n + ix]
    }
}

/// An artist's colour map ("colors_<id>", for example "colors_hanuman"): flat colours where the words go
/// (pink face, grey hair, gold jewellery ...), white or transparent where they don't (eyes, lines, background).
/// Each word is written in the colour of the area it lands in.
struct ColorRegionMap {
    static let size = 256
    let pixels: [UInt32]        // 0 = no words here, otherwise 0x01RRGGBB
    let palette: [UInt32]       // the main colours, most used first (at most 10)

    static func named(_ name: String) -> ColorRegionMap? {
        guard let image = UIImage(named: name), let cg = image.cgImage else { return nil }
        let n = size
        var data = [UInt8](repeating: 0, count: n * n * 4)
        let w = CGFloat(cg.width), h = CGFloat(cg.height)
        let scale = min(CGFloat(n) / w, CGFloat(n) / h)
        let drawn: Bool = data.withUnsafeMutableBytes { buffer -> Bool in
            guard let ctx = CGContext(data: buffer.baseAddress, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.interpolationQuality = .none
            ctx.draw(cg, in: CGRect(x: (CGFloat(n) - w * scale) / 2, y: (CGFloat(n) - h * scale) / 2,
                                    width: w * scale, height: h * scale))
            return true
        }
        guard drawn else { return nil }
        var pixels = [UInt32](repeating: 0, count: n * n)
        var counts: [UInt32: Int] = [:]
        for i in 0..<(n * n) {
            let a = data[i * 4 + 3]
            guard a > 128 else { continue }
            let r = data[i * 4], g = data[i * 4 + 1], b = data[i * 4 + 2]
            if r > 235 && g > 235 && b > 235 { continue }           // white means "no words"
            let colour = (UInt32(1) << 24) | (UInt32(r) << 16) | (UInt32(g) << 8) | UInt32(b)
            pixels[i] = colour
            counts[colour, default: 0] += 1
        }
        let minimum = max(1, n * n / 400)
        let palette = counts.filter { $0.value >= minimum }.sorted { $0.value > $1.value }.prefix(10).map { $0.key }
        guard !palette.isEmpty else { return nil }
        return ColorRegionMap(pixels: pixels, palette: Array(palette))
    }

    /// Which palette colour is at a point (unit space), or nil where there are no words.
    func paletteIndex(atX x: CGFloat, y: CGFloat) -> Int? {
        let n = ColorRegionMap.size
        let ix = min(n - 1, max(0, Int(x * CGFloat(n))))
        let iy = min(n - 1, max(0, Int(y * CGFloat(n))))
        let c = pixels[iy * n + ix]
        guard c != 0 else { return nil }
        func channel(_ v: UInt32, _ shift: UInt32) -> Int { Int((v >> shift) & 0xFF) }
        var best = 0
        var bestDistance = Int.max
        for (k, p) in palette.enumerated() {
            let dr = channel(c, 16) - channel(p, 16), dg = channel(c, 8) - channel(p, 8), db = channel(c, 0) - channel(p, 0)
            let d = dr * dr + dg * dg + db * db
            if d < bestDistance { bestDistance = d; best = k }
        }
        return best
    }

    /// Where words may go, at the grid size the layout uses.
    var mask: MaskGrid {
        let n = MaskGrid.size
        var ink = [Bool](repeating: false, count: n * n)
        for y in 0..<n {
            for x in 0..<n {
                let sx = x * ColorRegionMap.size / n, sy = y * ColorRegionMap.size / n
                ink[y * n + x] = pixels[sy * ColorRegionMap.size + sx] != 0
            }
        }
        return MaskGrid(ink: ink)
    }
}
