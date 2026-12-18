//
//  DiyaIcon.swift
//  Sumiran
//  Owner: shared: the whole team (agree changes together)
//
//  A small clay diya with its flame, used as an icon (for example for the streak on Profile).
//  It sizes itself like an SF Symbol of the given point size.
//

import SwiftUI

struct DiyaIcon: View {
    var size: CGFloat = 13
    var lamp: Color = JaapTheme.gold
    var flame: Color = Color(hex: 0xE8902E)

    var body: some View {
        Canvas { c, s in
            let w: CGFloat = s.width, h: CGFloat = s.height
            // the flame: a soft teardrop above the wick
            var f = Path()
            f.move(to: CGPoint(x: w * 0.5, y: h * 0.02))
            f.addQuadCurve(to: CGPoint(x: w * 0.5, y: h * 0.52), control: CGPoint(x: w * 0.78, y: h * 0.34))
            f.addQuadCurve(to: CGPoint(x: w * 0.5, y: h * 0.02), control: CGPoint(x: w * 0.22, y: h * 0.34))
            c.fill(f, with: .color(flame))
            // the clay lamp: a shallow bowl with a pointed lip on the right
            var bowl = Path()
            bowl.move(to: CGPoint(x: w * 0.04, y: h * 0.56))
            bowl.addLine(to: CGPoint(x: w * 0.96, y: h * 0.56))
            bowl.addQuadCurve(to: CGPoint(x: w * 0.5, y: h * 0.98), control: CGPoint(x: w * 0.86, y: h * 0.98))
            bowl.addQuadCurve(to: CGPoint(x: w * 0.04, y: h * 0.56), control: CGPoint(x: w * 0.14, y: h * 0.98))
            bowl.closeSubpath()
            c.fill(bowl, with: .color(lamp))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

#Preview {
    DiyaIcon(size: 40)
}
