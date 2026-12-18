//
//  PothiCloth.swift
//  Sumiran
//  Owner: Drashya · Pustika
//
//  The maroon cloth the Pustika book rests on.
//

import SwiftUI

// MARK: - The red cloth of a sacred book

/// Deep red cotton with a fine weave and a gold zari border at the top and bottom, like the cloth a pothi
/// is kept wrapped in.
struct PothiCloth: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x70283D), Color(hex: 0x4E1A2A)], startPoint: .top, endPoint: .bottom)
            Canvas { c, size in
                // the weave
                var y: CGFloat = 0
                while y < size.height {
                    var line = Path(); line.move(to: CGPoint(x: 0, y: y)); line.addLine(to: CGPoint(x: size.width, y: y))
                    c.stroke(line, with: .color(.black.opacity(0.08)), lineWidth: 1)
                    y += 3
                }
                // gold zari borders with a small repeating motif
                for top in [true, false] {
                    let by: CGFloat = top ? 0 : size.height - 34
                    let gold = Color(hex: 0xB8913F)
                    c.fill(Path(CGRect(x: 0, y: by + (top ? 22 : 4), width: size.width, height: 2)), with: .color(gold.opacity(0.55)))
                    c.fill(Path(CGRect(x: 0, y: by + (top ? 28 : 10), width: size.width, height: 1)), with: .color(gold.opacity(0.4)))
                    var x: CGFloat = 8
                    while x < size.width {
                        let my: CGFloat = by + (top ? 12 : 22)
                        var diamond = Path()
                        diamond.move(to: CGPoint(x: x, y: my - 4)); diamond.addLine(to: CGPoint(x: x + 4, y: my))
                        diamond.addLine(to: CGPoint(x: x, y: my + 4)); diamond.addLine(to: CGPoint(x: x - 4, y: my))
                        diamond.closeSubpath()
                        c.fill(diamond, with: .color(gold.opacity(0.5)))
                        x += 18
                    }
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
