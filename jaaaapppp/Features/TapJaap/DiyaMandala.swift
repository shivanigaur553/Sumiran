//
//  DiyaMandala.swift
//  Sumiran
//  Owner: Harshita · Tap Jaap
//
//  The Mandala style: one diya lit for each mantra, on a calm rangoli.
//

import SwiftUI

// MARK: - Mandala of diyas

/// 108 diyas in five rings around the mantra. Each chant lights the next diya, from the inside out;
/// the lit flames flicker and glow. With a goal of 27 or 54, each chant lights 4 or 2 diyas.
struct DiyaMandala: View {
    let count: Int
    let target: Int
    var centre: String = "ॐ"

    /// One diya for every chant of your goal (11 chants, 11 diyas), up to 108.
    private var total: Int { min(108, max(1, target)) }

    private var lit: Int {
        guard target > 0 else { return 0 }
        return min(total, Int((Double(count) / Double(target) * Double(total)).rounded(.down)))
    }

    private var progress: Double { Double(lit) / Double(total) }

    /// The diyas sit around the rangoli: one ring of big diyas for a small goal, up to three rings of
    /// smaller ones for a big goal, so they always fill the space. They light from the inner ring out.
    static func layout(_ n: Int) -> [(angle: Double, radius: CGFloat, size: CGFloat)] {
        let ringCount: Int = n <= 16 ? 1 : n <= 40 ? 2 : 3
        let radii: [CGFloat] = [[118], [94, 126], [84, 108, 132]][ringCount - 1]
        let gap: CGFloat = [60, 32, 24][ringCount - 1]
        let sum: CGFloat = radii.reduce(0, +)
        var counts: [Int] = radii.map { Int((CGFloat(n) * $0 / sum).rounded(.down)) }
        var k = ringCount - 1
        while counts.reduce(0, +) < n { counts[k] += 1; k = k == 0 ? ringCount - 1 : k - 1 }
        var out: [(angle: Double, radius: CGFloat, size: CGFloat)] = []
        for (r, c) in zip(radii, counts) where c > 0 {
            let arc: CGFloat = 2 * .pi * r / CGFloat(c)
            let size: CGFloat = min(26, arc * 0.68, gap * 0.6)
            let shift: Double = c % 2 == 0 ? 0 : .pi / Double(c)
            for j in 0..<c {
                out.append((angle: Double(j) / Double(c) * 2 * .pi - .pi / 2 + shift, radius: r, size: size))
            }
        }
        return out
    }

    var body: some View {
        ZStack {
            // the rangoli only redraws when a colour fills in
            Canvas { c, size in
                let scale: CGFloat = min(size.width, size.height) / 300
                c.translateBy(x: size.width / 2, y: size.height / 2)
                c.scaleBy(x: scale, y: scale)
                Rangoli.draw(&c, progress: progress, centre: centre)
            }
            .animation(.easeInOut(duration: 0.6), value: lit)

            TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: lit == 0)) { timeline in
                let t: Double = timeline.date.timeIntervalSinceReferenceDate
                Canvas { c, size in
                    let scale: CGFloat = min(size.width, size.height) / 300
                    let o = CGPoint(x: size.width / 2, y: size.height / 2)
                    c.clip(to: Path(ellipseIn: CGRect(x: o.x - 148 * scale, y: o.y - 148 * scale, width: 296 * scale, height: 296 * scale)))
                    for (index, d) in DiyaMandala.layout(total).enumerated() {
                        let p = CGPoint(x: o.x + CGFloat(cos(d.angle)) * d.radius * scale,
                                        y: o.y + CGFloat(sin(d.angle)) * d.radius * scale)
                        // a soft shadow on the floor
                        c.fill(Path(ellipseIn: CGRect(x: p.x - d.size * 0.62 * scale, y: p.y + d.size * 0.18 * scale,
                                                      width: d.size * 1.24 * scale, height: d.size * 0.24 * scale)),
                               with: .color(Color(hex: 0x3C1E14).opacity(0.3)))
                        DiyaPainter.diya(&c, at: p, size: d.size * scale, lit: index < lit, time: t, seed: Double(index))
                    }
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(lit) of \(total) diyas lit")
    }

}

// MARK: - The rangoli under the diyas

/// The rangoli under the diyas: fine gold lines on a dark floor that brighten from the centre out.
enum Rangoli {
    private static func point(_ r: Double, _ a: Double) -> CGPoint { CGPoint(x: cos(a) * r, y: sin(a) * r) }

    /// A pointed petal from radius r0 to r1, half as wide as `w` radians at its middle.
    private static func petal(_ r0: Double, _ r1: Double, _ a: Double, _ w: Double) -> Path {
        var p = Path()
        for k in 0...20 {
            let t = Double(k) / 20
            let q = point(r0 + (r1 - r0) * t, a + w * pow(sin(.pi * t), 0.8))
            if k == 0 { p.move(to: q) } else { p.addLine(to: q) }
        }
        for k in stride(from: 20, through: 0, by: -1) {
            let t = Double(k) / 20
            p.addLine(to: point(r0 + (r1 - r0) * t, a - w * pow(sin(.pi * t), 0.8)))
        }
        p.closeSubpath()
        return p
    }

    private static func scallop(_ r0: Double, _ r1: Double, _ a: Double, _ w: Double) -> Path {
        var p = Path()
        p.move(to: point(r0, a - w))
        for k in 0...20 {
            let t = Double(k) / 20
            p.addLine(to: point(r0 + (r1 - r0) * pow(sin(.pi * t), 0.6), a - w + 2 * w * t))
        }
        p.closeSubpath()
        return p
    }

    private static let gold = Color(hex: 0xD6AA64)

    /// A calm, dark temple floor with the rangoli in fine gold lines. Each part of the pattern grows
    /// brighter, with a faint saffron wash, as you chant, from the centre out; the light stays on the diyas.
    static func draw(_ c: inout GraphicsContext, progress: Double, centre: String) {
        func amount(_ start: Double) -> Double { min(1, max(0, (progress - start) / 0.18)) }
        func layer(_ paths: [Path], _ start: Double, width: CGFloat = 1) {
            let a = amount(start)
            for p in paths {
                c.fill(p, with: .color(Color(hex: 0xE69646).opacity(0.12 * a)))
                c.stroke(p, with: .color(gold.opacity(0.28 + 0.6 * a)), lineWidth: width)
            }
        }
        func circle(_ r: CGFloat) -> Path { Path(ellipseIn: CGRect(x: -r, y: -r, width: r * 2, height: r * 2)) }

        // the dark floor
        c.fill(circle(148), with: .radialGradient(Gradient(colors: [Color(hex: 0x6A2A3A), Color(hex: 0x48202D)]),
                                                  center: .zero, startRadius: 0, endRadius: 148))
        layer((0..<16).map { scallop(112, 142, Double($0) / 16 * 2 * .pi, .pi / 16 * 0.95) }, 0.62)
        layer((0..<12).map { petal(58, 124, Double($0) / 12 * 2 * .pi + .pi / 12, 0.2) }, 0.45)
        layer((0..<12).map { petal(70, 108, Double($0) / 12 * 2 * .pi + .pi / 12, 0.1) }, 0.45, width: 0.7)
        layer([circle(62), circle(56)], 0.3, width: 0.8)
        layer((0..<8).map { petal(14, 48, Double($0) / 8 * 2 * .pi, 0.36) }, 0.15)
        layer([circle(24)], 0)

        // a soft light in the centre to rest your eyes on, with the mantra's first word
        c.fill(circle(40), with: .radialGradient(Gradient(colors: [Color(hex: 0xFFBE5A).opacity(0.25 + 0.3 * progress), .clear]),
                                                 center: .zero, startRadius: 0, endRadius: 40))
        c.draw(Text(centre).font(.gotu(22)).foregroundStyle(Color(hex: 0xF6D28C)), at: .zero)
    }
}
