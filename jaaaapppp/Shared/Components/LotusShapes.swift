//
//  LotusShapes.swift
//  Sumiran
//  Owner: shared: the whole team (agree changes together)
//
//  Lotus petal shapes and the small lotus used as an icon.
//

import SwiftUI

// MARK: - Small drawings

/// A small outlined lotus.
struct MiniLotus: View {
    var size: CGFloat
    var color: Color

    var body: some View {
        ZStack {
            ForEach(0..<5, id: \.self) { i in
                LotusPetalShape()
                    .stroke(color, lineWidth: 1.1)
                    .frame(width: size * 0.30, height: size * 0.55)
                    .offset(y: -size * 0.275)
                    .rotationEffect(.degrees(Double(i - 2) * 30))
            }
        }
        .frame(width: size, height: size * 0.62)
        .offset(y: size * 0.12)
    }
}

struct LotusPetalShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w: CGFloat = rect.width
        let h: CGFloat = rect.height
        p.move(to: CGPoint(x: w / 2, y: h))
        p.addQuadCurve(to: CGPoint(x: w / 2, y: 0), control: CGPoint(x: w * 1.2, y: h * 0.45))
        p.addQuadCurve(to: CGPoint(x: w / 2, y: h), control: CGPoint(x: -w * 0.2, y: h * 0.45))
        p.closeSubpath()
        return p
    }
}

// MARK: - Lotus flower

struct LotusFlower: View {
    var size: CGFloat

    var body: some View {
        ZStack {
            ForEach(0..<7, id: \.self) { i in
                petal(angle: (Double(i) - 3) * 28, scale: 1)
            }
            ForEach(0..<5, id: \.self) { i in
                petal(angle: (Double(i) - 2) * 26, scale: 0.78)
            }
            Circle()
                .fill(JaapTheme.gold.opacity(0.9))
                .frame(width: size * 0.12, height: size * 0.12)
        }
        .frame(width: size, height: size)
    }

    private func petal(angle: Double, scale: CGFloat) -> some View {
        let h: CGFloat = size * 0.5 * scale
        let w: CGFloat = size * 0.26 * scale
        let fill = LinearGradient(
            colors: [Color(hex: 0xFFE3EA), Color(hex: 0xF28BA8)],
            startPoint: .top,
            endPoint: .bottom
        )
        return LotusPetalShape()
            .fill(fill)
            .overlay(LotusPetalShape().stroke(Color.white.opacity(0.7), lineWidth: 0.8))
            .frame(width: w, height: h)
            .offset(y: -h / 2)
            .rotationEffect(.degrees(angle))
    }
}
