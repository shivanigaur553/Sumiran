//
//  NameSlots.swift
//  Sumiran
//  Owner: Drashya · Pustika
//
//  Fits exactly N names inside a god's figure, as large as possible.
//

import SwiftUI
import UIKit

// MARK: - The figure's exact shape

/// The figure in a picture (everything that is not the white paper): a crisp mask, and for each row of
/// writing, where the figure starts and ends on that row. Worked out once per picture.
enum PictureShape {
    struct Figure {
        let mask: UIImage
        let grid: [Bool]            // n × n, row 0 at the top
        let n: Int
    }

    private static var shapes: [String: Figure] = [:]
    private static var spanCache: [String: [(y: CGFloat, x0: CGFloat, x1: CGFloat)]] = [:]

    static func of(asset: String, image: UIImage) -> Figure? {
        if let cached = shapes[asset] { return cached }
        guard let cg = image.cgImage else { return nil }
        let n = 512
        var pixels = [UInt8](repeating: 255, count: n * n * 4)
        pixels.withUnsafeMutableBytes { buffer in
            if let ctx = CGContext(data: buffer.baseAddress, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4,
                                   space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) {
                ctx.interpolationQuality = .high
                ctx.draw(cg, in: CGRect(x: 0, y: 0, width: n, height: n))
            }
        }
        var grid = [Bool](repeating: false, count: n * n)
        var maskBytes = [UInt8](repeating: 0, count: n * n * 4)
        for i in 0..<(n * n) {
            let r = pixels[i * 4], g = pixels[i * 4 + 1], b = pixels[i * 4 + 2]
            let inside: Bool = r < 240 || g < 240 || b < 240
            grid[i] = inside
            maskBytes[i * 4 + 3] = inside ? 255 : 0           // black, opaque only inside the figure
        }
        let provider = CGDataProvider(data: Data(maskBytes) as CFData)
        guard let provider,
              let maskCG = CGImage(width: n, height: n, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: n * 4,
                                   space: CGColorSpaceCreateDeviceRGB(),
                                   bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                                   provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        else { return nil }
        let shape = Figure(mask: UIImage(cgImage: maskCG), grid: grid, n: n)
        shapes[asset] = shape
        return shape
    }

    /// For rows of writing `line` tall (a fraction of the picture): each row's middle and where the figure
    /// begins and ends on it. Rows that miss the figure are left out.
    static func spans(asset: String, shape: Figure, line: CGFloat) -> [(y: CGFloat, x0: CGFloat, x1: CGFloat)] {
        let key = asset + ":\(Int(line * 10_000))"
        if let cached = spanCache[key] { return cached }
        let n = shape.n
        var out: [(y: CGFloat, x0: CGFloat, x1: CGFloat)] = []
        let rows = Int((1 / line).rounded(.up))
        for r in 0..<rows {
            let top = Int(CGFloat(r) * line * CGFloat(n)), bottom = min(n, Int(CGFloat(r + 1) * line * CGFloat(n)))
            var lo = n, hi = -1
            if top < bottom {
                for y in top..<bottom {
                    for x in 0..<n where shape.grid[y * n + x] {
                        lo = min(lo, x); hi = max(hi, x)
                    }
                }
            }
            if hi >= lo {
                out.append(((CGFloat(r) + 0.5) * line, CGFloat(lo) / CGFloat(n), CGFloat(hi + 1) / CGFloat(n)))
            }
        }
        spanCache[key] = out
        return out
    }
}

// MARK: - Micro-calligraphy

/// One place for one name in the picture: its centre and size, as fractions of the square picture.
struct NameSlot {
    let x: CGFloat
    let y: CGFloat
    let width: CGFloat
    let height: CGFloat
}

/// Lays the name out in even rows across the figure, as large as possible while exactly `count` names fit
/// inside it: so each chant writes one name, and the last chant of the goal fills the figure.
enum NameSlots {
    private static var cache: [String: (slots: [NameSlot], fontSize: CGFloat)] = [:]

    /// `fontSize` is a fraction of the picture's side.
    static func make(asset: String, figure: PictureShape.Figure, name: String, count: Int) -> (slots: [NameSlot], fontSize: CGFloat) {
        let key = "\(asset):\(name):\(count)"
        if let cached = cache[key] { return cached }
        // the name's width for a font of size 1
        let unit: CGFloat = (name as NSString).size(withAttributes: [.font: AppFont.uiFont(size: 100)]).width / 100
        var best: (slots: [NameSlot], fontSize: CGFloat) = ([], 0.02)
        var size: CGFloat = 0.12
        while size > 0.008 {
            let line: CGFloat = size * 1.3
            let slotWidth: CGFloat = unit * size + size * 0.45
            var slots: [NameSlot] = []
            for (row, span) in PictureShape.spans(asset: asset, shape: figure, line: line).enumerated() {
                // only the part of each row that is inside the figure on both sides of the name
                let usable: CGFloat = span.x1 - span.x0
                let n = Int(usable / slotWidth)
                guard n > 0 else { continue }
                let start: CGFloat = span.x0 + (usable - CGFloat(n) * slotWidth) / 2 + (row % 2 == 0 ? 0 : slotWidth * 0.08)
                for i in 0..<n {
                    let cx: CGFloat = start + (CGFloat(i) + 0.5) * slotWidth
                    // keep a name only if the whole of it sits on the figure, so no name is ever cut by the outline
                    let half: CGFloat = unit * size / 2
                    let points: [(CGFloat, CGFloat)] = [(cx, span.y), (cx - half, span.y), (cx + half, span.y),
                                                        (cx, span.y - size * 0.45), (cx, span.y + size * 0.45),
                                                        (cx - half, span.y + size * 0.4), (cx + half, span.y - size * 0.4)]
                    let inside: Bool = points.allSatisfy { p in
                        let gx = min(figure.n - 1, max(0, Int(p.0 * CGFloat(figure.n))))
                        let gy = min(figure.n - 1, max(0, Int(p.1 * CGFloat(figure.n))))
                        return figure.grid[gy * figure.n + gx]
                    }
                    if inside {
                        slots.append(NameSlot(x: cx, y: span.y, width: unit * size, height: line))
                    }
                }
            }
            best = (Array(slots.prefix(count)), size)
            if slots.count >= count { break }
            size *= 0.94
        }
        cache[key] = best
        return best
    }
}
