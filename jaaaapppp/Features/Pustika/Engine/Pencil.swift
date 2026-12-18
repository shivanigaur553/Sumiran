//
//  Pencil.swift
//  Sumiran
//  Owner: Drashya · Pustika
//
//  The pencil drawn while a name is written.
//

import SwiftUI

// MARK: - Painting: words, then the pencil

// MARK: - Pencil drawn from plain SwiftUI shapes

enum PencilGeometry {
    static let angle: CGFloat = 58 * CGFloat.pi / 180

    /// A point on the pencil. `along` runs from the tip to the eraser, `across` is the width.
    static func local(_ along: CGFloat, _ across: CGFloat) -> CGPoint {
        let x: CGFloat = cos(angle) * along + sin(angle) * across
        let y: CGFloat = -sin(angle) * along + cos(angle) * across
        return CGPoint(x: x, y: y)
    }

    static let bounds: CGRect = {
        let corners: [CGPoint] = [
            PencilGeometry.local(0, 0), PencilGeometry.local(16, -5), PencilGeometry.local(16, 5),
            PencilGeometry.local(77, -5), PencilGeometry.local(77, 5)
        ]
        var minX = corners[0].x, maxX = corners[0].x, minY = corners[0].y, maxY = corners[0].y
        for p in corners {
            minX = min(minX, p.x); maxX = max(maxX, p.x)
            minY = min(minY, p.y); maxY = max(maxY, p.y)
        }
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }()

    static var aspect: CGFloat { bounds.width / bounds.height }

    /// Where the graphite tip sits inside the glyph's frame, as a fraction of its width and height.
    static var tipUnit: CGPoint {
        CGPoint(x: (0 - bounds.minX) / bounds.width, y: (0 - bounds.minY) / bounds.height)
    }
}

struct PencilPart: Shape {
    /// Flat list: along, across, along, across ...
    let points: [CGFloat]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let b = PencilGeometry.bounds
        var i = 0
        while i + 1 < points.count {
            let p = PencilGeometry.local(points[i], points[i + 1])
            let x: CGFloat = rect.minX + (p.x - b.minX) / b.width * rect.width
            let y: CGFloat = rect.minY + (p.y - b.minY) / b.height * rect.height
            if i == 0 {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                path.addLine(to: CGPoint(x: x, y: y))
            }
            i += 2
        }
        path.closeSubpath()
        return path
    }
}

struct PencilGlyph: View {
    var height: CGFloat = 150

    var body: some View {
        ZStack {
            PencilPart(points: [16, -5, 16, 5, 62, 5, 62, -5]).fill(Color(hex: 0xF2A33A))
            PencilPart(points: [16, 0, 16, 5, 62, 5, 62, 0]).fill(Color(hex: 0xD98A1F).opacity(0.7))
            PencilPart(points: [0, 0, 16, -5, 16, 5]).fill(Color(hex: 0xE9C79B))
            PencilPart(points: [0, 0, 6, -1.9, 6, 1.9]).fill(Color(hex: 0x3A2A24))
            PencilPart(points: [62, -5, 62, 5, 68, 5, 68, -5]).fill(Color(hex: 0xB9B9C0))
            PencilPart(points: [68, -5, 68, 5, 77, 5, 77, -5]).fill(Color(hex: 0xE88AA0))
        }
        .frame(width: height * PencilGeometry.aspect, height: height)
        .shadow(color: Color.black.opacity(0.18), radius: 3, x: 2, y: 3)
    }

    /// The centre the glyph needs so that its graphite tip lands exactly on `tip`.
    static func center(forTip tip: CGPoint, height: CGFloat) -> CGPoint {
        let width: CGFloat = height * PencilGeometry.aspect
        let u = PencilGeometry.tipUnit
        return CGPoint(x: tip.x + width * (0.5 - u.x), y: tip.y + height * (0.5 - u.y))
    }
}

enum PencilPainter {
    private static func polygon(_ points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        for point in points.dropFirst() {
            path.addLine(to: point)
        }
        path.closeSubpath()
        return path
    }

    /// Draws a pencil whose graphite tip is at `tip`, leaning to the right.
    static func draw(_ context: inout GraphicsContext, tip: CGPoint, scale: CGFloat) {
        let angle: CGFloat = 58 * CGFloat.pi / 180
        let dirX: CGFloat = cos(angle)
        let dirY: CGFloat = -sin(angle)
        let nrmX: CGFloat = sin(angle)
        let nrmY: CGFloat = cos(angle)

        func pt(_ along: CGFloat, _ across: CGFloat) -> CGPoint {
            let x: CGFloat = tip.x + (dirX * along + nrmX * across) * scale
            let y: CGFloat = tip.y + (dirY * along + nrmY * across) * scale
            return CGPoint(x: x, y: y)
        }

        let wood = polygon([pt(0, 0), pt(16, -5), pt(16, 5)])
        let graphite = polygon([pt(0, 0), pt(6, -1.9), pt(6, 1.9)])
        let body = polygon([pt(16, -5), pt(16, 5), pt(62, 5), pt(62, -5)])
        let shade = polygon([pt(16, 0), pt(16, 5), pt(62, 5), pt(62, 0)])
        let ferrule = polygon([pt(62, -5), pt(62, 5), pt(68, 5), pt(68, -5)])
        let eraser = polygon([pt(68, -5), pt(68, 5), pt(77, 5), pt(77, -5)])

        context.fill(body, with: .color(Color(hex: 0xF2A33A)))
        context.fill(shade, with: .color(Color(hex: 0xD98A1F).opacity(0.7)))
        context.fill(wood, with: .color(Color(hex: 0xE9C79B)))
        context.fill(graphite, with: .color(Color(hex: 0x3A2A24)))
        context.fill(ferrule, with: .color(Color(hex: 0xB9B9C0)))
        context.fill(eraser, with: .color(Color(hex: 0xE88AA0)))
    }
}
