//
//  LotusPond.swift
//  Sumiran
//  Owner: Harshita · Tap Jaap
//
//  The Lotus style: a 3D lotus on a pond that opens as you chant.
//

import SwiftUI

// MARK: - Visual 3: Lotus

struct LotusVisual: View {
    let progress: Double

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            LotusPond(progress: progress, time: timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000))
        }
        .frame(width: 300, height: 300)
        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: progress)
    }
}

/// A lotus on a still pond, drawn in 3D: every petal is a curved, cupped surface that tilts open,
/// seen from a little above. Petals open one by one from the outside in. A soft warm light grows
/// behind it, the lotus sways a little and shows in the water, and rings spread slowly.
private struct LotusPond: View, Animatable {
    var progress: Double
    var time: Double = 0
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    private static let tilt: Double = 28 * .pi / 180          // the camera looks down this much
    private static let centre = CGPoint(x: 150, y: 200)
    /// (petals, how far they open in degrees, turn offset, length, width) from the outside in
    private static let rings: [(n: Int, open: Double, turn: Double, length: Double, width: Double)] =
        [(9, 82, 0, 92, 38), (8, 60, 0.5, 80, 32), (6, 34, 0.25, 64, 26)]

    private struct Petal {
        let outline: Path
        let depth: Double
        let facing: Double          // > 0: the outer side faces us
        let light: Double
        let base: CGPoint
        let tip: CGPoint
        let veins: [CGPoint]
        let veinRoot: CGPoint
    }

    var body: some View {
        Canvas { c, _ in
            drawAura(&c)
            drawPond(&c)
            let petals = makePetals().sorted { $0.depth < $1.depth }
            let swayDegrees: Double = sin(time * 0.6) * 1.6
            let root = CGPoint(x: Self.centre.x, y: Self.centre.y + 8)

            // its reflection in the water
            c.drawLayer { r in
                r.clip(to: Path(ellipseIn: CGRect(x: 6, y: 176, width: 288, height: 112)))
                r.opacity = 0.22
                r.translateBy(x: 0, y: root.y * 2)
                r.scaleBy(x: 1, y: -1)
                r.translateBy(x: root.x, y: root.y); r.rotate(by: .degrees(-swayDegrees)); r.translateBy(x: -root.x, y: -root.y)
                for p in petals { drawPetal(&r, p, plain: true) }
            }
            drawRipples(&c)

            // the lotus, swaying gently
            c.drawLayer { l in
                l.translateBy(x: root.x, y: root.y); l.rotate(by: .degrees(swayDegrees)); l.translateBy(x: -root.x, y: -root.y)
                var podDrawn = false
                for p in petals {
                    if !podDrawn && p.depth > 0 { drawPod(&l); podDrawn = true }
                    drawPetal(&l, p)
                }
                if !podDrawn { drawPod(&l) }
            }
        }
        .accessibilityHidden(true)
    }

    private static func project(_ x: Double, _ y: Double, _ z: Double) -> (CGPoint, Double) {
        let y2 = y * cos(tilt) - z * sin(tilt)
        let z2 = y * sin(tilt) + z * cos(tilt)
        let k = 600 / (600 - z2)
        return (CGPoint(x: centre.x + CGFloat(x * k), y: centre.y - CGFloat(y2 * k)), z2)
    }

    private func makePetals() -> [Petal] {
        let total = Self.rings.reduce(0) { $0 + $1.n }
        var out: [Petal] = []
        var j = 0
        for ring in Self.rings {
            for i in 0..<ring.n {
                var f = min(1, max(0, progress * Double(total) - Double(j)))
                f = f * f * (3 - 2 * f)
                j += 1
                let phi = (10 + (ring.open - 10) * f) * .pi / 180
                let th = (Double(i) + ring.turn) / Double(ring.n) * 2 * .pi
                out.append(petal(theta: th, phi: phi, length: ring.length, width: ring.width))
            }
        }
        return out
    }

    private func petal(theta th: Double, phi: Double, length L: Double, width W: Double) -> Petal {
        let r = (cos(th), 0.0, sin(th)), t = (-sin(th), 0.0, cos(th))
        let d = (r.0 * sin(phi), cos(phi), r.2 * sin(phi))                 // along the petal
        let n = (r.0 * cos(phi), -sin(phi), r.2 * cos(phi))               // its outer side
        let base = (r.0 * 10, 0.0, r.2 * 10)
        func point(_ s: Double, _ u: Double) -> (CGPoint, Double) {
            let curl = -0.35 * u * u / W + 8 * s * s                      // edges cup in, tip bends out
            return Self.project(base.0 + t.0 * u + d.0 * s * L + n.0 * curl,
                                base.1 + t.1 * u + d.1 * s * L + n.1 * curl,
                                base.2 + t.2 * u + d.2 * s * L + n.2 * curl)
        }
        let steps = 14
        let veinWidth: Double = W * pow(sin(.pi * 0.82), 0.85) * (1 - 0.15 * 0.82)
        let veins: [CGPoint] = [-0.7, -0.35, 0, 0.35, 0.7].map { f in
            point(0.82, f * veinWidth).0
        }
        var path = Path()
        for k in 0...steps {
            let s = Double(k) / Double(steps)
            let hw = W * pow(sin(.pi * min(s, 0.999)), 0.85) * (1 - 0.15 * s)
            let p = point(s, hw).0
            if k == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        for k in stride(from: steps, through: 0, by: -1) {
            let s = Double(k) / Double(steps)
            let hw = W * pow(sin(.pi * min(s, 0.999)), 0.85) * (1 - 0.15 * s)
            path.addLine(to: point(s, -hw).0)
        }
        path.closeSubpath()
        let middle = Self.project(base.0 + d.0 * L / 2 + n.0, base.1 + d.1 * L / 2 + n.1, base.2 + d.2 * L / 2 + n.2)
        return Petal(outline: path,
                     depth: middle.1,
                     facing: n.1 * sin(Self.tilt) + n.2 * cos(Self.tilt),
                     light: max(0, -0.4 * n.0 + 0.6 * n.1 + 0.7 * n.2),
                     base: Self.project(base.0, base.1, base.2).0,
                     tip: Self.project(base.0 + d.0 * L, base.1 + d.1 * L, base.2 + d.2 * L).0,
                     veins: veins,
                     veinRoot: point(0.2, 0).0)
    }

    private func shade(_ rgb: (Double, Double, Double), _ k: Double) -> Color {
        Color(.sRGB, red: min(1, rgb.0 / 255 * k), green: min(1, rgb.1 / 255 * k), blue: min(1, rgb.2 / 255 * k), opacity: 1)
    }

    private func drawPetal(_ c: inout GraphicsContext, _ p: Petal, plain: Bool = false) {
        let k = 0.78 + 0.3 * p.light
        let (baseRGB, tipRGB) = p.facing > 0 ? ((250.0, 226.0, 232.0), (226.0, 84.0, 128.0))
                                             : ((255.0, 240.0, 236.0), (240.0, 140.0, 170.0))
        c.fill(p.outline, with: .linearGradient(Gradient(stops: [
            .init(color: shade(baseRGB, k), location: 0),
            .init(color: shade(((baseRGB.0 + tipRGB.0) / 2, (baseRGB.1 + tipRGB.1) / 2 + 20, (baseRGB.2 + tipRGB.2) / 2 + 10), k), location: 0.55),
            .init(color: shade(tipRGB, k), location: 1)]), startPoint: p.base, endPoint: p.tip))
        if plain { return }
        // soft light veins running up the petal, and a glowing edge
        var veins = Path()
        for v in p.veins {
            veins.move(to: p.veinRoot)
            veins.addQuadCurve(to: v, control: CGPoint(x: (p.veinRoot.x + v.x) / 2 + (p.tip.x - v.x) * 0.2, y: (p.veinRoot.y + v.y) / 2))
        }
        c.stroke(veins, with: .color(Color(hex: 0xFFFFFF).opacity(p.facing > 0 ? 0.14 : 0.2)), lineWidth: 0.6)
        c.stroke(p.outline, with: .color(Color(hex: 0xC8466E).opacity(0.35)), lineWidth: 0.8)
        c.stroke(p.outline, with: .color(Color(hex: 0xFFF0F4).opacity(0.25)), lineWidth: 0.4)
    }

    /// A warm golden glow behind the lotus that grows as it opens.
    private func drawAura(_ c: inout GraphicsContext) {
        let glow = 0.08 + 0.22 * progress
        let centre = CGPoint(x: 150, y: 165)
        c.fill(Path(ellipseIn: CGRect(x: 0, y: 15, width: 300, height: 300)),
               with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE3A6).opacity(glow), Color(hex: 0xFFC27A).opacity(glow * 0.45), .clear]),
                                     center: centre, startRadius: 0, endRadius: 150))
    }

    /// Rings that spread slowly out across the water from the stem.
    private func drawRipples(_ c: inout GraphicsContext) {
        for k in 0..<3 {
            let f = (time / 4 + Double(k) / 3).truncatingRemainder(dividingBy: 1)
            let rx = 40 + 110 * f, ry = rx * 0.3
            c.stroke(Path(ellipseIn: CGRect(x: 150 - rx, y: 214 - ry, width: rx * 2, height: ry * 2)),
                     with: .color(.white.opacity(0.35 * (1 - f))), lineWidth: 1.2)
        }
    }

    /// The golden seed pod and stamens, seen once the flower opens.
    private func drawPod(_ c: inout GraphicsContext) {
        guard progress > 0.2 else { return }
        let a = min(1, (progress - 0.2) / 0.3)
        for k in 0..<20 {
            let th = Double(k) / 20 * 2 * .pi
            let q1 = Self.project(cos(th) * 14, 12, sin(th) * 14).0
            let q2 = Self.project(cos(th) * 20, 22, sin(th) * 20).0
            var stamen = Path(); stamen.move(to: q1); stamen.addLine(to: q2)
            c.stroke(stamen, with: .color(Color(hex: 0xF0BE3C).opacity(a)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
        let p = Self.project(0, 14, 0).0
        c.fill(Path(ellipseIn: CGRect(x: p.x - 15, y: p.y - 7, width: 30, height: 14)), with: .color(Color(hex: 0xD6BE50).opacity(a)))
        c.fill(Path(ellipseIn: CGRect(x: p.x - 14, y: p.y - 9, width: 28, height: 12)), with: .color(Color(hex: 0xE8D66E).opacity(a)))
        for k in 0..<6 {
            let th = Double(k) / 6 * 2 * .pi
            c.fill(Path(ellipseIn: CGRect(x: p.x + CGFloat(cos(th)) * 8 - 1.2, y: p.y - 3 + CGFloat(sin(th)) * 2, width: 2.4, height: 2)),
                   with: .color(Color(hex: 0x96822A).opacity(a)))
        }
    }

    private func drawPond(_ c: inout GraphicsContext) {
        let pond = Path(ellipseIn: CGRect(x: 6, y: 176, width: 288, height: 112))
        c.fill(pond, with: .radialGradient(Gradient(colors: [Color(hex: 0x6F96A0), Color(hex: 0x8FB0B6), Color(hex: 0xB5CCCC)]),
                                           center: CGPoint(x: 150, y: 228), startRadius: 10, endRadius: 150))
        // the dawn sky caught on the water
        c.fill(Path(ellipseIn: CGRect(x: 60, y: 186, width: 180, height: 30)),
               with: .radialGradient(Gradient(colors: [Color(hex: 0xFFD9A0).opacity(0.12 + 0.18 * progress), .clear]),
                                     center: CGPoint(x: 150, y: 200), startRadius: 0, endRadius: 90))
        for (x, y, rx, ry, col) in [(48.0, 250.0, 36.0, 13.0, 0x46823C), (256.0, 240.0, 30.0, 10.0, 0x508C40), (214.0, 272.0, 26.0, 9.0, 0x407838)] {
            c.fill(Path(ellipseIn: CGRect(x: x - rx, y: y - ry + 2, width: rx * 2, height: ry * 2)), with: .color(Color(hex: 0x285028)))
            c.fill(Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2)), with: .color(Color(hex: UInt(col))))
            var notch = Path()
            notch.move(to: CGPoint(x: x, y: y)); notch.addLine(to: CGPoint(x: x + rx, y: y - 4)); notch.addLine(to: CGPoint(x: x + rx, y: y + 4))
            c.fill(notch, with: .color(Color(hex: 0x8FB0B6)))
        }
        c.fill(Path(ellipseIn: CGRect(x: 90, y: 214, width: 120, height: 22)), with: .color(Color(hex: 0x1E4646).opacity(0.35)))
    }
}
