//
//  DiyaPainter.swift
//  Sumiran
//  Owner: shared: the whole team (agree changes together)
//
//  Draws one clay diya (lit or not) into a Canvas. Used by Tap Jaap's Mandala style and Auto Jaap's lamp.
//

import SwiftUI

enum DiyaPainter {
    /// One clay diya. When lit: a flickering flame and its warm glow.
    static func diya(_ c: inout GraphicsContext, at p: CGPoint, size s: CGFloat, lit: Bool, time t: Double, seed: Double) {
        if lit {
            let flicker: CGFloat = 1 + CGFloat(sin(t * 9 + seed * 1.7) * 0.08 + sin(t * 13.3 + seed) * 0.05)
            c.fill(Path(ellipseIn: CGRect(x: p.x - s * 1.3, y: p.y - s * 1.6, width: s * 2.6, height: s * 2.6)),
                   with: .radialGradient(Gradient(colors: [Color(hex: 0xFFB347).opacity(0.28), Color.clear]),
                                         center: CGPoint(x: p.x, y: p.y - s * 0.3), startRadius: 0, endRadius: s * 1.3))
            var flame = Path()
            let top = CGPoint(x: p.x + CGFloat(sin(t * 7 + seed)) * s * 0.06, y: p.y - s * 1.05 * flicker)
            flame.move(to: CGPoint(x: p.x, y: p.y - s * 0.12))
            flame.addQuadCurve(to: top, control: CGPoint(x: p.x + s * 0.34, y: p.y - s * 0.4))
            flame.addQuadCurve(to: CGPoint(x: p.x, y: p.y - s * 0.12), control: CGPoint(x: p.x - s * 0.34, y: p.y - s * 0.4))
            c.fill(flame, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFF6C8), Color(hex: 0xFFC14A), Color(hex: 0xF07A1E)]),
                                                startPoint: CGPoint(x: p.x, y: p.y - s * 0.15), endPoint: top))
        }
        // the clay bowl
        var bowl = Path()
        bowl.move(to: CGPoint(x: p.x - s * 0.55, y: p.y - s * 0.08))
        bowl.addQuadCurve(to: CGPoint(x: p.x + s * 0.55, y: p.y - s * 0.08), control: CGPoint(x: p.x, y: p.y + s * 0.55))
        bowl.closeSubpath()
        c.fill(bowl, with: .linearGradient(Gradient(colors: lit ? [Color(hex: 0xC8783A), Color(hex: 0x7A3A1E)] : [Color(hex: 0x6E3A28), Color(hex: 0x3E1E14)]),
                                           startPoint: CGPoint(x: p.x, y: p.y - s * 0.1), endPoint: CGPoint(x: p.x, y: p.y + s * 0.3)))
        c.fill(Path(ellipseIn: CGRect(x: p.x - s * 0.55, y: p.y - s * 0.16, width: s * 1.1, height: s * 0.18)),
               with: .color(lit ? Color(hex: 0xE09A50) : Color(hex: 0x5A2E20)))
    }
}
