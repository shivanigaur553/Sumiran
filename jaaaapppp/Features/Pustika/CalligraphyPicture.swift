//
//  CalligraphyPicture.swift
//  Sumiran
//  Owner: Drashya · Pustika
//
//  The god's picture made of tiny written names, clipped to the figure.
//

import SwiftUI
import UIKit

/// A picture written in micro-calligraphy: even rows of the god's name, one name for each chant, each
/// taking the picture's own light and dark so the figure's shading is made of the name. Everything is cut
/// exactly to the figure's outline: nothing is ever written outside it. `progress` (0...1) is how much of
/// the goal is done; the name being written appears from left to right.
struct CalligraphyPicture: View {
    let asset: String
    let name: String
    /// Names in the finished picture: the goal (27, 54 or 108).
    var count: Int = 108
    let progress: Double
    /// How visible the figure is before it is written.
    var tracing: Double = 0.14
    /// True only while a chant is being written: the pencil moves.
    var writing: Bool = false

    var body: some View {
        if let image = UIImage(named: asset), let figure = PictureShape.of(asset: asset, image: image) {
            let layout = NameSlots.make(asset: asset, figure: figure, name: name, count: max(1, count))
            let written: Double = progress * Double(layout.slots.count)
            GeometryReader { geo in
                let side: CGFloat = min(geo.size.width, geo.size.height)
                let fontSize: CGFloat = layout.fontSize * side
                ZStack {
                    // the figure, faint, so the whole page can be seen before it is written
                    Image(uiImage: image)
                        .resizable()
                        .opacity(tracing)
                    // the names written so far, each letter in the picture's own light and dark
                    Image(uiImage: image)
                        .resizable()
                        .contrast(1.3)
                        .mask { NamesCanvas(slots: layout.slots, written: written, fontSize: fontSize, name: name) }
                }
                .frame(width: side, height: side)
                .mask(Image(uiImage: figure.mask).resizable())      // strictly inside the figure
                .overlay {
                    if writing && progress > 0 && progress < 1 {
                        let index: Int = min(layout.slots.count - 1, Int(written))
                        let slot: NameSlot = layout.slots[max(0, index)]
                        let part: CGFloat = CGFloat(written - Double(index))
                        let tip = CGPoint(x: (slot.x - slot.width / 2 + slot.width * part) * side, y: slot.y * side)
                        let height: CGFloat = side / 300 * PencilGeometry.bounds.height
                        PencilGlyph(height: height)
                            .position(PencilGlyph.center(forTip: tip, height: height))
                            .allowsHitTesting(false)
                    }
                }
                .blendMode(.multiply)                               // the paper shows through
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .aspectRatio(1, contentMode: .fit)
            .accessibilityLabel("A picture of the god, written in the name")
        }
    }
}

/// The names written so far, in black (used as a mask): whole names for finished chants, and the one being
/// written shown from left to right.
private struct NamesCanvas: View {
    let slots: [NameSlot]
    let written: Double
    let fontSize: CGFloat
    let name: String

    var body: some View {
        Canvas { c, size in
            let text = c.resolve(Text(name).font(.gotu(fontSize)).foregroundStyle(.black))
            let whole: Int = min(slots.count, Int(written))
            let part: CGFloat = CGFloat(written - Double(whole))
            for i in 0..<min(slots.count, whole + (part > 0 ? 1 : 0)) {
                let s = slots[i]
                let centre = CGPoint(x: s.x * size.width, y: s.y * size.height)
                let w: CGFloat = s.width * size.width, h: CGFloat = s.height * size.height
                let fraction: CGFloat = i < whole ? 1 : part
                var one = c
                one.clip(to: Path(CGRect(x: centre.x - w / 2 - 2, y: centre.y - h / 2, width: (w + 4) * fraction, height: h)))
                one.draw(text, at: centre)
            }
        }
    }
}
