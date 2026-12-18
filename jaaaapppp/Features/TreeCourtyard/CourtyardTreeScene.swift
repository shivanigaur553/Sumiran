//
//  CourtyardTreeScene.swift
//  Sumiran
//  Owner: Shivani · Tree & Courtyard
//
//  The courtyard (aangan) scene: arched wall with lit niches, tile floor, the planter, the tree with its beads, falling leaves and tilt depth.
//

import SwiftUI

private func hx(_ hex: String) -> Color {
    let s = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
    var v: UInt64 = 0
    Scanner(string: s).scanHexInt64(&v)
    return Color(.sRGB, red: Double((v >> 16) & 255) / 255, green: Double((v >> 8) & 255) / 255,
                 blue: Double(v & 255) / 255, opacity: 1)
}

private func dtFrac(_ x: Double) -> Double { x - floor(x) }

private func dtBead(_ c: GraphicsContext, at p: CGPoint, r: Double) {
    guard r > 0.8 else { return }
    let rect = CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)
    c.fill(Path(ellipseIn: rect.offsetBy(dx: 0.8, dy: 1.4)), with: .color(Color.black.opacity(0.18)))
    c.draw(c.resolve(Image("bead_rudraksha")), in: rect)        // the real-looking bead
}

// MARK: - Where the tree goes

/// Places the tree in a scene of any size. The tree is drawn in its own 360 × 400 space (the pictures,
/// the beads and the planter all use it); this turns that space into the scene's points.
struct TreePlacement {
    let scale: CGFloat
    let origin: CGPoint

    /// The tree's space: the planter's foot is at y 378 (with its shadow), the crown's top at about y 46.
    static let unitTop: CGFloat = 46
    static let unitBottom: CGFloat = 380

    /// `top` and `bottom`: where the crown may start and where the planter must end, in scene points.
    init(size: CGSize, top: CGFloat, bottom: CGFloat) {
        let byHeight: CGFloat = max(0.2, bottom - top) / (Self.unitBottom - Self.unitTop)
        let byWidth: CGFloat = (size.width - 12) / 300            // the crown, with room to sway
        scale = min(byHeight, byWidth)
        origin = CGPoint(x: size.width / 2 - 180 * scale, y: bottom - Self.unitBottom * scale)
    }

    func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: origin.x + x * scale, y: origin.y + y * scale) }

    /// Where the back wall meets the floor: just behind the planter.
    var horizon: CGFloat { origin.y + 298 * scale }
}

// MARK: - The courtyard behind the tree

/// A warm home courtyard (aangan): a lime-washed wall with a deep arch framing the tree, two wall niches with
/// diyas, and a terracotta tile floor running towards you. It fills whatever space it is given.
private struct CourtyardBackdrop: View {
    let place: TreePlacement
    var time: Double = 0
    /// The canvas is a little larger than the scene (so its edges never show as it moves): where the scene starts in it.
    var margin: CGSize = .zero

    var body: some View {
        Canvas { c, size in
            let W: CGFloat = size.width, H: CGFloat = size.height
            let s: CGFloat = place.scale
            let horizon: CGFloat = min(H, place.horizon + margin.height)
            let cx: CGFloat = W / 2

            // the wall: warm lime-wash, a little deeper towards the floor
            c.fill(Path(CGRect(x: 0, y: 0, width: W, height: horizon)),
                   with: .linearGradient(Gradient(colors: [hx("F6E7D4"), hx("F0D7BA"), hx("E8C7A2")]),
                                         startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: 0, y: horizon)))

            // the arch, framing the tree: an outer band, then the deep glowing recess
            let archW: CGFloat = min(W * 0.86, 330 * s)
            // the arch's top sits just above the crown, so the whole arch frames the tree below the mantra card
            let archTop: CGFloat = max(-40, place.origin.y + margin.height + 28 * s)
            func arch(_ inset: CGFloat) -> Path {
                let w: CGFloat = archW / 2 - inset
                let top: CGFloat = archTop + inset
                let spring: CGFloat = top + w * 0.95          // where the curve meets the straight sides
                var p = Path()
                p.move(to: CGPoint(x: cx - w, y: horizon))
                p.addLine(to: CGPoint(x: cx - w, y: spring))
                p.addQuadCurve(to: CGPoint(x: cx, y: top), control: CGPoint(x: cx - w, y: top + w * 0.05))
                p.addQuadCurve(to: CGPoint(x: cx + w, y: spring), control: CGPoint(x: cx + w, y: top + w * 0.05))
                p.addLine(to: CGPoint(x: cx + w, y: horizon))
                p.closeSubpath()
                return p
            }
            c.fill(arch(0), with: .linearGradient(Gradient(colors: [hx("D9A47C"), hx("C98B63")]),
                                                  startPoint: CGPoint(x: cx - archW / 2, y: 0), endPoint: CGPoint(x: cx + archW / 2, y: 0)))
            c.fill(arch(9 * s), with: .color(hx("EBC9A4")))
            c.fill(arch(14 * s), with: .linearGradient(Gradient(colors: [hx("F3D3A8"), hx("EFC48E")]),
                                                       startPoint: CGPoint(x: 0, y: archTop), endPoint: CGPoint(x: 0, y: horizon)))
            // warm light from the doorway at the back, behind the tree
            let glowR: CGFloat = archW * 0.55
            c.drawLayer { g in
                g.clip(to: arch(14 * s))
                g.fill(Path(ellipseIn: CGRect(x: cx - glowR, y: horizon - glowR * 1.5, width: glowR * 2, height: glowR * 2)),
                       with: .radialGradient(Gradient(colors: [hx("FFF0C8").opacity(0.95), hx("FFE2A6").opacity(0.4), .clear]),
                                             center: CGPoint(x: cx, y: horizon - glowR * 0.5), startRadius: 0, endRadius: glowR))
                // the inner doorway, a paler arch
                let dw: CGFloat = archW * 0.27
                var door = Path()
                door.move(to: CGPoint(x: cx - dw, y: horizon))
                door.addLine(to: CGPoint(x: cx - dw, y: horizon - dw * 1.9))
                door.addQuadCurve(to: CGPoint(x: cx, y: horizon - dw * 2.7), control: CGPoint(x: cx - dw, y: horizon - dw * 2.6))
                door.addQuadCurve(to: CGPoint(x: cx + dw, y: horizon - dw * 1.9), control: CGPoint(x: cx + dw, y: horizon - dw * 2.6))
                door.addLine(to: CGPoint(x: cx + dw, y: horizon))
                door.closeSubpath()
                g.fill(door, with: .color(hx("FFF3D6").opacity(0.75)))
            }

            // a low terracotta skirting where wall meets floor
            c.fill(Path(CGRect(x: 0, y: horizon - 7 * s, width: W, height: 7 * s)), with: .color(hx("C07A55").opacity(0.55)))

            // two wall niches with diyas, one each side of the arch
            let nicheW: CGFloat = 30 * s, nicheH: CGFloat = 40 * s
            let nicheY: CGFloat = horizon - max(70 * s, (horizon - archTop) * 0.42)
            for side in [-1.0, 1.0] {
                let nx: CGFloat = cx + CGFloat(side) * (archW / 2 + (W / 2 - archW / 2) * 0.5)
                guard nx - nicheW / 2 > 2, nx + nicheW / 2 < W - 2 else { continue }   // only where there is wall
                var n = Path()
                n.move(to: CGPoint(x: nx - nicheW / 2, y: nicheY + nicheH))
                n.addLine(to: CGPoint(x: nx - nicheW / 2, y: nicheY + nicheW / 2))
                n.addQuadCurve(to: CGPoint(x: nx + nicheW / 2, y: nicheY + nicheW / 2), control: CGPoint(x: nx, y: nicheY - nicheW * 0.45))
                n.addLine(to: CGPoint(x: nx + nicheW / 2, y: nicheY + nicheH))
                n.closeSubpath()
                c.fill(Path(ellipseIn: CGRect(x: nx - nicheW * 1.4, y: nicheY - nicheW * 0.6, width: nicheW * 2.8, height: nicheH * 1.8)),
                       with: .radialGradient(Gradient(colors: [hx("FFD27A").opacity(0.35), .clear]),
                                             center: CGPoint(x: nx, y: nicheY + nicheH * 0.55), startRadius: 0, endRadius: nicheW * 1.4))
                c.fill(n, with: .linearGradient(Gradient(colors: [hx("C98A5E"), hx("E9B477")]),
                                                startPoint: CGPoint(x: nx, y: nicheY), endPoint: CGPoint(x: nx, y: nicheY + nicheH)))
                c.stroke(n, with: .color(hx("B36F4A").opacity(0.6)), lineWidth: max(1, 1.2 * s))
                // the diya: a clay bowl and a flickering flame
                let flick: CGFloat = 1 + 0.08 * CGFloat(sin(time * 9 + side * 2) + sin(time * 13.7))
                let bowl = CGRect(x: nx - nicheW * 0.3, y: nicheY + nicheH * 0.72, width: nicheW * 0.6, height: nicheW * 0.22)
                c.fill(Path(ellipseIn: bowl), with: .color(hx("8E4A2A")))
                var flame = Path()
                let fb = CGPoint(x: nx, y: bowl.minY + 1)
                let fh: CGFloat = nicheW * 0.36 * flick
                flame.move(to: fb)
                flame.addQuadCurve(to: CGPoint(x: nx, y: fb.y - fh), control: CGPoint(x: nx + nicheW * 0.14, y: fb.y - fh * 0.45))
                flame.addQuadCurve(to: fb, control: CGPoint(x: nx - nicheW * 0.14, y: fb.y - fh * 0.45))
                c.fill(flame, with: .linearGradient(Gradient(colors: [hx("FFF4C2"), hx("FFB43C"), hx("F07A1E")]),
                                                    startPoint: CGPoint(x: nx, y: fb.y - fh), endPoint: fb))
            }

            // the floor: terracotta tiles running towards you
            guard horizon < H else { return }
            let floorRect = CGRect(x: 0, y: horizon, width: W, height: H - horizon)
            c.fill(Path(floorRect), with: .linearGradient(Gradient(colors: [hx("D79A72"), hx("C9845E"), hx("B97350")]),
                                                          startPoint: CGPoint(x: 0, y: horizon), endPoint: CGPoint(x: 0, y: H)))
            c.drawLayer { g in
                g.clip(to: Path(floorRect))
                let vp = CGPoint(x: cx, y: horizon - (H - horizon) * 0.9)          // vanishing point above the horizon
                let grout: GraphicsContext.Shading = .color(hx("F1CDB0").opacity(0.4))
                for i in -14...14 {
                    let xBottom: CGFloat = cx + CGFloat(i) * 46 * s
                    var line = Path()
                    let t: CGFloat = (horizon - vp.y) / (H - vp.y)
                    line.move(to: CGPoint(x: vp.x + (xBottom - vp.x) * t, y: horizon))
                    line.addLine(to: CGPoint(x: xBottom, y: H))
                    g.stroke(line, with: grout, lineWidth: max(0.8, s))
                }
                var y: CGFloat = horizon
                var step: CGFloat = 10 * s
                while y < H {
                    g.stroke(Path { p in p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: W, y: y)) },
                             with: grout, lineWidth: max(0.8, s))
                    y += step
                    step *= 1.32
                }
                // light from the arch falling on the floor
                g.fill(Path(ellipseIn: CGRect(x: cx - archW * 0.55, y: horizon - 20 * s, width: archW * 1.1, height: 120 * s)),
                       with: .radialGradient(Gradient(colors: [hx("FFE0B0").opacity(0.35), .clear]),
                                             center: CGPoint(x: cx, y: horizon + 20 * s), startRadius: 0, endRadius: archW * 0.55))
            }
        }
        .allowsHitTesting(false)
    }
}

/// The square raised planter of plastered brick the tree grows in, drawn in the tree's 360 × 400 space.
private struct PlanterBox: View {
    var body: some View {
        Canvas { c, _ in
            let backY: CGFloat = 308, frontY: CGFloat = 334, bottomY: CGFloat = 374
            let backHalf: CGFloat = 100, frontHalf: CGFloat = 114
            // soft shadow on the floor
            c.fill(Path(ellipseIn: CGRect(x: 180 - frontHalf - 12, y: bottomY - 8, width: (frontHalf + 12) * 2, height: 18)),
                   with: .color(Color.black.opacity(0.16)))
            // the front face: plastered brick, lit from the left
            let face = Path(CGRect(x: 180 - frontHalf, y: frontY, width: frontHalf * 2, height: bottomY - frontY))
            c.fill(face, with: .linearGradient(Gradient(colors: [hx("C98C66"), hx("B77551"), hx("A0603F")]),
                                               startPoint: CGPoint(x: 180 - frontHalf, y: 0), endPoint: CGPoint(x: 180 + frontHalf, y: 0)))
            // a carved band along the face
            c.stroke(Path { p in
                p.move(to: CGPoint(x: 180 - frontHalf + 6, y: frontY + 12)); p.addLine(to: CGPoint(x: 180 + frontHalf - 6, y: frontY + 12))
                p.move(to: CGPoint(x: 180 - frontHalf + 6, y: bottomY - 8)); p.addLine(to: CGPoint(x: 180 + frontHalf - 6, y: bottomY - 8))
            }, with: .color(hx("E7B994").opacity(0.55)), lineWidth: 1)
            // the rim: the top of the walls, paler where the light falls
            var rim = Path()
            rim.move(to: CGPoint(x: 180 - backHalf - 8, y: backY - 4))
            rim.addLine(to: CGPoint(x: 180 + backHalf + 8, y: backY - 4))
            rim.addLine(to: CGPoint(x: 180 + frontHalf + 4, y: frontY + 1))
            rim.addLine(to: CGPoint(x: 180 - frontHalf - 4, y: frontY + 1))
            rim.closeSubpath()
            c.fill(rim, with: .linearGradient(Gradient(colors: [hx("F1D4B4"), hx("DDB08A")]),
                                              startPoint: CGPoint(x: 0, y: backY), endPoint: CGPoint(x: 0, y: frontY)))
            // the soil inside
            var soil = Path()
            soil.move(to: CGPoint(x: 180 - backHalf + 4, y: backY))
            soil.addLine(to: CGPoint(x: 180 + backHalf - 4, y: backY))
            soil.addLine(to: CGPoint(x: 180 + frontHalf - 8, y: frontY - 4))
            soil.addLine(to: CGPoint(x: 180 - frontHalf + 8, y: frontY - 4))
            soil.closeSubpath()
            c.fill(soil, with: .linearGradient(Gradient(colors: [hx("4A3022"), hx("6A4632")]),
                                               startPoint: CGPoint(x: 0, y: backY), endPoint: CGPoint(x: 0, y: frontY)))
            // a little texture in the earth
            for i in 0..<70 {
                let fx: CGFloat = CGFloat(dtFrac(Double(i) * 0.618))
                let fy: CGFloat = CGFloat(dtFrac(Double(i) * 0.371 + 0.2))
                let y: CGFloat = backY + 3 + fy * (frontY - backY - 9)
                let half: CGFloat = backHalf + (frontHalf - backHalf) * fy - 10
                let x: CGFloat = 180 - half + fx * half * 2
                c.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 1.6, height: 1.2)),
                       with: .color((i % 3 == 0 ? hx("8A6448") : hx("33231A")).opacity(0.8)))
            }
        }
        .frame(width: 360, height: 400)
        .allowsHitTesting(false)
    }
}

/// Now and then a leaf lets go of the crown and drifts down to the courtyard floor (in the tree's space).
private struct FallingLeaves: View {
    let time: Double

    var body: some View {
        Canvas { c, _ in
            for i in 0..<4 {
                let period: Double = 9 + Double(i) * 2.3
                let f: Double = (time / period + Double(i) * 0.37).truncatingRemainder(dividingBy: 1)
                guard f < 0.6 else { continue }                           // most of the time, no leaf
                let k: Double = f / 0.6
                let startX: Double = 360 * (0.3 + 0.4 * dtFrac(Double(i) * 0.618))
                let x: Double = startX + sin(k * .pi * 3 + Double(i)) * 18 + k * 24
                let y: Double = 170 + k * 220
                let angle: Double = sin(k * .pi * 4 + Double(i)) * 0.9
                let alpha: Double = min(1, (1 - k) * 4) * 0.9
                var leaf = c
                leaf.translateBy(x: x, y: y)
                leaf.rotate(by: .radians(angle))
                leaf.scaleBy(x: 1, y: 0.55 + 0.45 * abs(cos(k * .pi * 3)))     // turning as it falls
                var shape = Path()
                shape.move(to: CGPoint(x: -6, y: 0))
                shape.addQuadCurve(to: CGPoint(x: 6, y: 0), control: CGPoint(x: 0, y: -4))
                shape.addQuadCurve(to: CGPoint(x: -6, y: 0), control: CGPoint(x: 0, y: 4))
                leaf.fill(shape, with: .color((i % 2 == 0 ? hx("5E8A3A") : hx("9C9A46")).opacity(alpha)))
            }
        }
        .frame(width: 360, height: 400)
        .allowsHitTesting(false)
    }
}

// MARK: - The scene

/// The Rudraksha tree in the courtyard. `beads` (0...108) hang on it. The courtyard fills the whole frame;
/// the tree stands in its planter between `treeTop` and `treeBottom` (scene points; nil = fit the frame).
/// The layers shift a little with the phone's tilt, the crown sways in the breeze, the diyas flicker and a leaf
/// falls now and then. When `harvestStart` is set, the beads leave the tree one by one and are strung into a mala.
struct BeadTreeScene: View {
    var beads: Int
    var harvestStart: Date? = nil
    /// Where the crown may begin and where the planter ends, in this view's points. nil: the whole tree fits the frame.
    var treeTop: CGFloat? = nil
    var treeBottom: CGFloat? = nil
    var onTap: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let place = TreePlacement(size: geo.size,
                                      top: treeTop ?? geo.size.height * 0.02,
                                      bottom: treeBottom ?? geo.size.height * 0.99)
            TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion && harvestStart == nil)) { timeline in
                let t: Double = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 100_000)
                let tilt: CGPoint = reduceMotion ? .zero : TiltReader.shared.tilt()
                // a slow drift of its own, so the depth shows even when the phone is still
                let px: CGFloat = reduceMotion ? 0 : tilt.x + CGFloat(sin(t * 0.21)) * 0.35
                let py: CGFloat = reduceMotion ? 0 : tilt.y * 0.6 + CGFloat(sin(t * 0.17 + 1)) * 0.2
                let sway: Double = reduceMotion ? 0 : sin(t * 0.8) * 1.2 + sin(t * 1.9) * 0.35

                ZStack(alignment: .topLeading) {
                    CourtyardBackdrop(place: place, time: t, margin: CGSize(width: 12, height: 8))
                        .frame(width: geo.size.width + 24, height: geo.size.height + 16)
                        .offset(x: -12 + px * 4, y: -8 + py * 2)

                    treeGroup(t: t, sway: sway, timeline: timeline.date)
                        .frame(width: 360, height: 400)
                        .scaleEffect(place.scale, anchor: .topLeading)
                        .offset(x: place.origin.x + px * 12, y: place.origin.y + py * 4)
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            }
        }
        .clipped()
        .onAppear { TiltReader.shared.start() }
        .onDisappear { TiltReader.shared.stop() }
    }

    /// The planter, the tree and its beads, in the tree's own 360 × 400 space.
    private func treeGroup(t: Double, sway: Double, timeline date: Date) -> some View {
        let stage: TreeStage = TreeStage.of(beads: beads, harvesting: harvestStart != nil)
        let elapsed: Double? = harvestStart.map { date.timeIntervalSince($0) }
        // a real tree in the breeze: the trunk barely moves, the crown (and the beads hanging in it)
        // sways more, and its leaves stir a little on their own
        let calm: Bool = harvestStart != nil
        let crownSway: Double = calm ? 0 : sway + sin(t * 2.7 + 0.6) * 0.25
        let stir: CGFloat = calm ? 0 : CGFloat(sin(t * 3.4)) * 0.006
        return ZStack(alignment: .topLeading) {
            PlanterBox()
            ZStack(alignment: .topLeading) {
                Image(stage.asset)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 360, height: 360)
                    .scaleEffect(stage.growScale(beads: beads), anchor: UnitPoint(x: 0.5, y: 0.86))
                    .position(x: 180, y: 210)
                    .rotationEffect(.degrees(calm ? 0 : sway * 0.5), anchor: UnitPoint(x: 0.5, y: 0.84))
                ZStack(alignment: .topLeading) {
                    Image(stage.crownAsset)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 360, height: 360)
                        .scaleEffect(x: 1 + stir, y: 1 - stir * 0.5, anchor: .center)
                        .scaleEffect(stage.growScale(beads: beads), anchor: UnitPoint(x: 0.5, y: 0.86))
                        .position(x: 180, y: 210)
                    Canvas { c, _ in
                        BeadTreePainter.draw(c, beads: beads, harvestElapsed: elapsed)
                    }
                    .frame(width: 360, height: 400)
                }
                .frame(width: 360, height: 400)
                .rotationEffect(.degrees(crownSway), anchor: UnitPoint(x: 0.5, y: 0.84))
            }
            .saturation(0.95)
            .id(stage)
            .transition(.opacity)
            .frame(width: 360, height: 400)
            FallingLeaves(time: t)
        }
        .frame(width: 360, height: 400)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .animation(.easeInOut(duration: 0.8), value: stage)
    }
}

enum BeadTreePainter {
    static let perMala = 108
    /// Seconds between one bead and the next leaving the tree, and the time each one flies.
    static let gap: Double = 0.022
    static let flight: Double = 0.55
    static var harvestDuration: Double { Double(perMala - 1) * gap + flight }

    /// Where the i-th bead hangs on the flourished tree (where the beads leave from to become a mala).
    static func treeSpot(_ i: Int) -> CGPoint {
        let spots = TreeStage.flourishedSpots
        return TreeStage.flourished.point(spots[i % spots.count], scale: 1)
    }

    /// Beads that have no place on the young plant yet rest on the soil around it.
    static func soilSpot(_ k: Int) -> CGPoint {
        let side: CGFloat = k % 2 == 0 ? -1 : 1
        let step: Int = k / 2
        let row: Int = step / 7
        let x: CGFloat = 180 + side * (22 + CGFloat(step % 7) * 10 + CGFloat(row) * 5)
        let depth: CGFloat = CGFloat(row % 3) * 7                     // spread over the planter's soil
        return CGPoint(x: x, y: 316 + depth + CGFloat(row / 3) * 2)
    }

    /// Where the i-th bead sits on the finished mala: a circle, starting just right of the guru bead.
    static func ringSpot(_ i: Int) -> CGPoint {
        let a: Double = Double.pi / 2 + (Double(i) + 0.5) / Double(perMala) * Double.pi * 2
        return CGPoint(x: 180 + cos(a) * 118, y: 205 + sin(a) * 118)
    }

    static func draw(_ c: GraphicsContext, beads: Int, harvestElapsed: Double?) {
        guard let e = harvestElapsed else {
            let n: Int = min(max(beads, 0), perMala)
            let stage = TreeStage.of(beads: n, harvesting: false)
            let scale: CGFloat = stage.growScale(beads: n)
            let spots = stage.spots
            let big: Bool = stage == .growing || stage == .flourished
            // on the seed stage the seed itself is the first bead
            let onSoilFrom: Int = stage == .seed ? 1 : 0
            let onPlant: Int = stage == .seed ? 0 : min(n, spots.count)
            for i in 0..<onPlant {
                let p = stage.point(spots[i], scale: scale)
                var stalk = Path()
                stalk.move(to: CGPoint(x: p.x, y: p.y - 6))
                stalk.addLine(to: CGPoint(x: p.x, y: p.y - 2.5))
                c.stroke(stalk, with: .color(Color(hex: 0x5E6B2E)), lineWidth: 1)
                dtBead(c, at: p, r: big ? 3.6 : 4.4)
            }
            let resting: Int = max(0, n - onPlant - onSoilFrom)
            for k in 0..<min(resting, 40) {
                dtBead(c, at: soilSpot(k), r: 3.8)
            }
            return
        }
        let done: Bool = e >= harvestDuration
        if done {
            // the finished mala glows
            let glow: Double = min(1, (e - harvestDuration) / 0.6)
            c.fill(Path(ellipseIn: CGRect(x: 40, y: 65, width: 280, height: 280)),
                   with: .radialGradient(Gradient(colors: [hx("FFE9A0").opacity(0.2 * glow), Color.clear]),
                                         center: CGPoint(x: 180, y: 205), startRadius: 90, endRadius: 140))
        }
        // the thread of the mala appears as the beads arrive
        let strung: Double = min(1, max(0, (e - flight) / (harvestDuration - flight)))
        if strung > 0 {
            var thread = Path()
            thread.addArc(center: CGPoint(x: 180, y: 205), radius: 118, startAngle: .radians(Double.pi / 2),
                          endAngle: .radians(Double.pi / 2 + strung * Double.pi * 2), clockwise: false)
            c.stroke(thread, with: .color(hx("C8902E").opacity(0.8)), lineWidth: 1)
        }
        // the beads, one by one, leaving the tree in an arc and taking their place on the mala
        for i in 0..<perMala {
            let t: Double = min(1, max(0, (e - Double(i) * gap) / flight))
            let k: Double = t * t * (3 - 2 * t)
            let from = treeSpot(i), to = ringSpot(i)
            let lift: Double = sin(Double.pi * k) * 38
            let p = CGPoint(x: from.x + (to.x - from.x) * k, y: from.y + (to.y - from.y) * k - lift)
            dtBead(c, at: p, r: 4.0 - 0.6 * k)
        }
        if done {
            // the guru bead and its saffron tassel
            let g = CGPoint(x: 180, y: 205 + 118 + 4)
            dtBead(c, at: g, r: 6.5)
            var tassel = Path()
            tassel.move(to: CGPoint(x: g.x - 4, y: g.y + 6))
            tassel.addLine(to: CGPoint(x: g.x + 4, y: g.y + 6))
            tassel.addLine(to: CGPoint(x: g.x + 6, y: g.y + 26))
            tassel.addLine(to: CGPoint(x: g.x - 6, y: g.y + 26))
            tassel.closeSubpath()
            c.fill(tassel, with: .linearGradient(Gradient(colors: [hx("F5A623"), hx("E8661A")]),
                                                 startPoint: CGPoint(x: g.x, y: g.y + 6), endPoint: CGPoint(x: g.x, y: g.y + 26)))
        }
    }
}
