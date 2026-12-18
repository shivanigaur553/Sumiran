//
//  HangingMala.swift
//  Sumiran
//  Owner: Harshita · Tap Jaap
//
//  The hanging mala: beads on a thread, the active bead in the centre, and the sumeru bead.
//

import SwiftUI

// MARK: - Settings sheet (opens from the mantra pill while chanting)

// MARK: - The hanging string

/// Seven rudraksha beads on a thread. The big one in the middle glows and has two arcs on each side.
/// Each bead is a real, numbered bead: when the count goes up, every bead slides down one place, the
/// bead above grows into the glowing spot, a new bead appears at the top and the lowest one slips away,
/// like pulling a mala through your fingers. It scales to whatever height it is given.
struct HangingMala: View {
    let count: Int
    var kind: MalaKind = .rudraksha
    /// Beads in the round: bead 0 and bead target + 1 are the sumeru, where the mala starts and ends.
    var target: Int = 108
    /// How far the finger is pulling the beads down right now.
    var pull: CGFloat = 0

    private struct Stop: Identifiable {
        let id: Int
        let size: CGFloat       // diameter on a 353-point-wide screen
    }

    /// The beads on screen, top to bottom. They sit close together on the string, like a real mala,
    /// with the bead under your thumb in the middle and a little larger.
    private let stops: [Stop] = [
        Stop(id: 0, size: 48),
        Stop(id: 1, size: 52),
        Stop(id: 2, size: 56),
        Stop(id: 3, size: 60),
        Stop(id: 4, size: 98),      // the bead under your thumb
        Stop(id: 5, size: 60),
        Stop(id: 6, size: 56),
        Stop(id: 7, size: 52),
        Stop(id: 8, size: 48)
    ]

    private let focalIndex = 4

    /// Where each stop sits: bead touching bead, with room for a knot between them, centred on the screen.
    private func stopY(_ index: Int, scale: CGFloat, centre: CGFloat) -> CGFloat {
        let knot: CGFloat = 7 * scale
        var y: CGFloat = centre
        if index < focalIndex {
            for i in stride(from: focalIndex, to: index, by: -1) {
                y -= (stops[i].size + stops[i - 1].size) / 2 * scale + knot
            }
        } else if index > focalIndex {
            for i in focalIndex..<index {
                y += (stops[i].size + stops[i + 1].size) / 2 * scale + knot
            }
        }
        return y
    }

    var body: some View {
        GeometryReader { geo in
            let h: CGFloat = geo.size.height
            let w: CGFloat = geo.size.width
            let scale: CGFloat = max(0.6, min(w / 353, 1.3))

            ZStack {
                thread(height: h)
                    .position(x: w / 2, y: h * 0.965 / 2)

                ForEach(visibleBeads, id: \.self) { number in
                    let index: Int = focalIndex - (number - count)
                    let stop: Stop = stops[index]
                    bead(number: number, stop: stop, scale: scale)
                        .position(x: w / 2, y: stopY(index, scale: scale, centre: h * 0.5) + pull * 0.45)
                        .transition(
                            .asymmetric(
                                insertion: .opacity.combined(with: .offset(y: -40 * scale)),
                                removal: .opacity.combined(with: .offset(y: 40 * scale))
                            )
                        )
                }
            }
            .frame(width: w, height: h)
            // each bead slides into place and settles exactly at the centre, without a bounce
            .animation(.spring(response: 0.38, dampingFraction: 0.9), value: count)
        }
    }

    /// The bead numbers on screen: four still to come above, the current one, and four already done below.
    /// Nothing is drawn past the sumeru at either end.
    private var visibleBeads: [Int] {
        Array((count - focalIndex)...(count + focalIndex)).filter { $0 >= 0 && $0 <= target + 1 }
    }

    private func isSumeru(_ number: Int) -> Bool { number == 0 || number == target + 1 }

    /// The silk the beads are strung on: red for rudraksha and sphatik, saffron for the wood and seed malas.
    private var threadColour: Color {
        switch kind {
        case .rudraksha: Color(hex: 0xA3261C)
        case .raktaChandan, .sphatik: Color(hex: 0xC0392B)
        default: Color(hex: 0xE8A317)
        }
    }

    /// A small knot of silk above every bead, the way a real mala is tied.
    private func knot(diameter d: CGFloat) -> some View {
        Capsule()
            .fill(threadColour)
            .frame(width: d * 0.2, height: d * 0.11)
            .offset(y: -d * 0.55)
    }

    private func thread(height: CGFloat) -> some View {
        let colour = threadColour
        return ZStack(alignment: .bottom) {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [colour.opacity(0), colour, colour],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 3, height: height * 0.965)
            Circle()
                .fill(Color(hex: 0xC88C5A))
                .frame(width: 9, height: 9)
                .offset(y: 5)
        }
        .frame(width: 12, height: height * 0.965)
    }

    /// Every bead is drawn at the largest size and scaled down, so the size change animates smoothly as it slides.
    private func bead(number: Int, stop: Stop, scale: CGFloat) -> some View {
        let largest: CGFloat = stops[focalIndex].size
        let isFocal: Bool = number == count
        let glow: Color = Color.black.opacity(isFocal ? 0.35 : 0.25)
        return Group {
            if isSumeru(number) {
                // the sumeru: a bigger bead with a tassel pointing away from the beads
                SumeruBead(kind: kind, diameter: largest * scale, tasselUp: number != 0)
                    .scaleEffect(min(1, stop.size * 1.3 / largest))
            } else {
                ZStack {
                    knot(diameter: largest * scale)
                    MalaBeadView(kind: kind, diameter: largest * scale, seed: abs(number) % 97 + 5)
                }
                .scaleEffect(stop.size / largest)
            }
        }
        .shadow(color: glow, radius: isFocal ? 6 * scale : 2 * scale, x: 0, y: isFocal ? 3 : 2)
        .zIndex(isSumeru(number) ? 1 : 0)
    }

}

// MARK: - The sumeru

/// The sumeru (guru bead): where the mala begins and ends. A bead with gold caps and a silk tassel.
struct SumeruBead: View {
    let kind: MalaKind
    let diameter: CGFloat
    var tasselUp = false

    var body: some View {
        ZStack {
            tassel
                .frame(width: diameter * 0.62, height: diameter * 0.95)
                .offset(y: diameter * 0.78)
                .rotationEffect(.degrees(tasselUp ? 180 : 0))
            MalaBeadView(kind: kind, diameter: diameter, seed: 3)
            ForEach([-1.0, 1.0], id: \.self) { side in
                Capsule()
                    .fill(LinearGradient(colors: [Color(hex: 0xA8823E), Color(hex: 0x7E5F2A)],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: diameter * 0.34, height: diameter * 0.12)
                    .offset(y: side * diameter * 0.49)
            }
        }
        .frame(width: diameter, height: diameter)
    }

    /// A gold knot and a fan of saffron silk threads.
    private var tassel: some View {
        Canvas { c, size in
            let w: CGFloat = size.width, h: CGFloat = size.height
            let top = CGPoint(x: w / 2, y: 0)
            for i in 0..<15 {
                let t: CGFloat = CGFloat(i) / 14 - 0.5
                var thread = Path()
                thread.move(to: CGPoint(x: w / 2 + t * w * 0.18, y: h * 0.22))
                thread.addQuadCurve(to: CGPoint(x: w / 2 + t * w * 0.9, y: h * (0.96 - abs(t) * 0.12)),
                                    control: CGPoint(x: w / 2 + t * w * 0.35, y: h * 0.6))
                let shade: Double = 0.8 + 0.2 * cos(Double(i) * 1.7)
                c.stroke(thread, with: .color(Color(.sRGB, red: 0.86 * shade, green: 0.32 * shade, blue: 0.08 * shade, opacity: 1)),
                         style: StrokeStyle(lineWidth: max(1, w * 0.05), lineCap: .round))
            }
            var cord = Path(); cord.move(to: top); cord.addLine(to: CGPoint(x: w / 2, y: h * 0.18))
            c.stroke(cord, with: .color(Color(hex: 0xC0392B)), lineWidth: max(1, w * 0.07))
            c.fill(Path(roundedRect: CGRect(x: w * 0.34, y: h * 0.13, width: w * 0.32, height: h * 0.13), cornerRadius: w * 0.05),
                   with: .linearGradient(Gradient(colors: [Color(hex: 0xFFE39A), Color(hex: 0xB07D22)]),
                                         startPoint: CGPoint(x: 0, y: h * 0.13), endPoint: CGPoint(x: 0, y: h * 0.26)))
        }
    }
}
