//
//  WritingViews.swift
//  Sumiran
//  Owner: Drashya · Pustika
//
//  The views that write names onto the page with the pencil, one name at a time.
//

import SwiftUI

private enum WritingPainter {
    /// Symbols are numbered: 0..<n dark ink, n..<2n saffron, then n words for each colour of the colour map.
    static func symbolID(for word: PlacedWord, in layout: WritingLayout) -> Int {
        let n: Int = layout.words.count
        if let k = word.colorIndex { return word.wordIndex + n * (2 + k) }
        return word.accent ? word.wordIndex + n : word.wordIndex
    }

    static func draw(_ context: inout GraphicsContext, size: CGSize, layout: WritingLayout,
                     progress: Double, time: Double, showPencil: Bool) {
        let w: CGFloat = size.width
        let h: CGFloat = size.height
        let total: Int = layout.placed.count
        guard total > 0 else { return }

        let position: Double = progress * Double(total)
        let done: Int = min(Int(position), total)
        let fraction: CGFloat = CGFloat(position - Double(done))

        for i in 0..<done {
            let word = layout.placed[i]
            let symbolID: Int = WritingPainter.symbolID(for: word, in: layout)
            guard let symbol = context.resolveSymbol(id: symbolID) else { continue }
            context.draw(symbol, at: CGPoint(x: word.x * w, y: word.y * h), anchor: .leading)
        }
        guard done < total else { return }

        // the word being written right now appears from left to right
        let current = layout.placed[done]
        let origin = CGPoint(x: current.x * w, y: current.y * h)
        let currentID: Int = WritingPainter.symbolID(for: current, in: layout)
        if let symbol = context.resolveSymbol(id: currentID) {
            var clipped = context
            let reveal = CGRect(x: origin.x - 2, y: origin.y - 0.02 * h,
                                width: current.width * w * fraction + 2, height: 0.04 * h)
            clipped.clip(to: Path(reveal))
            clipped.draw(symbol, at: origin, anchor: .leading)
        }

        if showPencil {
            let wobble: CGFloat = CGFloat(sin(time * 38)) * 0.8
            let tip = CGPoint(x: origin.x + current.width * w * fraction,
                              y: origin.y + 0.012 * h + wobble)
            PencilPainter.draw(&context, tip: tip, scale: w / 300)
        }
    }
}

struct WritingCanvas: View {
    let layout: WritingLayout
    let progress: Double
    let time: Double
    let showPencil: Bool
    let fontPoints: CGFloat
    /// Whether a chant is being written right now (only then does the pencil move on a picture).
    var writing: Bool = true

    var body: some View {
        if let asset = layout.pictureAsset {
            CalligraphyPicture(asset: asset, name: layout.words.joined(separator: " "), count: layout.pictureNames,
                               progress: progress, writing: writing)
        } else {
            wordsCanvas
        }
    }

    private var wordsCanvas: some View {
        ZStack {
            if layout.ruleGap > 0 {
                NotebookRules(layout: layout, fontPoints: fontPoints)
            }
            Canvas { context, size in
                WritingPainter.draw(&context, size: size, layout: layout,
                                    progress: progress, time: time, showPencil: showPencil)
            } symbols: {
                // One list, so every symbol has its own number: 0..<n dark ink, n..<2n saffron,
                // then n more for each colour of the artist's colour map. (Two lists both counting from 0
                // gave two views the same ID, and iOS stops the app when that happens.)
                ForEach(0..<(layout.words.count * (2 + layout.palette.count)), id: \.self) { index in
                    let count: Int = layout.words.count
                    let bucket: Int = index / count
                    Text(layout.words[index % count])
                        .font(.gotu(fontPoints))
                        .foregroundStyle(WritingCanvas.ink(bucket: bucket, palette: layout.palette))
                        .tag(index)
                }
            }
            if let lineArt = layout.lineArt {
                Image(lineArt)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .allowsHitTesting(false)
            }
        }
    }

    static func ink(bucket: Int, palette: [UInt32]) -> Color {
        switch bucket {
        case 0: return Color(hex: 0x3A2A24)
        case 1: return Color(hex: 0xD6621C)
        default:
            let k = bucket - 2
            return k < palette.count ? Color(hex: UInt(palette[k])) : Color(hex: 0x3A2A24)
        }
    }
}

/// Shows the written page. With no start date it is drawn complete; with one,
/// the pencil writes it word by word.
struct MantraWritingView: View {
    let layout: WritingLayout
    var startDate: Date? = nil
    var onFinished: () -> Void = {}

    private var duration: Double {
        if layout.pictureAsset != nil { return 14 }
        return max(6, min(16, Double(layout.placed.count) * 0.035))
    }

    @ViewBuilder
    private func pencilOverlay(progress: Double, time: Double, size: CGSize) -> some View {
        if progress < 1 && !layout.placed.isEmpty {
            let tip: CGPoint = penTip(progress: progress, time: time, size: size)
            let glyphHeight: CGFloat = size.width / 300 * PencilGeometry.bounds.height
            PencilGlyph(height: glyphHeight)
                .position(PencilGlyph.center(forTip: tip, height: glyphHeight))
        }
    }

    /// Where the pencil tip is: at the end of the word being written.
    private func penTip(progress: Double, time: Double, size: CGSize) -> CGPoint {
        let total: Int = layout.placed.count
        let position: Double = progress * Double(total)
        let done: Int = min(Int(position), total - 1)
        let fraction: CGFloat = CGFloat(position - Double(done))
        let current = layout.placed[done]
        let wobble: CGFloat = CGFloat(sin(time * 38)) * 0.8
        let x: CGFloat = (current.x + current.width * fraction) * size.width
        let y: CGFloat = current.y * size.height + 0.012 * size.height + wobble
        return CGPoint(x: x, y: y)
    }

    var body: some View {
        GeometryReader { geo in
            let fontPoints: CGFloat = geo.size.width * layout.fontUnit
            if let start = startDate {
                TimelineView(.animation) { timeline in
                    let elapsed: Double = timeline.date.timeIntervalSince(start)
                    let progress: Double = min(max(elapsed / duration, 0), 1)
                    ZStack {
                        WritingCanvas(layout: layout, progress: progress, time: elapsed,
                                      showPencil: false, fontPoints: fontPoints)
                        pencilOverlay(progress: progress, time: elapsed, size: geo.size)
                    }
                }
                .task(id: start) {
                    try? await Task.sleep(for: .seconds(duration))
                    if !Task.isCancelled { onFinished() }
                }
            } else {
                WritingCanvas(layout: layout, progress: 1, time: 0,
                              showPencil: false, fontPoints: fontPoints)
            }
        }
    }
}

/// The page while you chant: the writing grows by one mantra per chant, and the pencil writes
/// each new mantra in about a second.
struct ChantWritingView: View {
    let layout: WritingLayout
    let progress: Double                    // 0...1, where the writing should be
    /// Chants on the whole page (27, 54 or 108), so the pencil knows how much one chant is.
    var goal: Int = 108

    @State private var from: Double = 0
    @State private var to: Double = 0
    @State private var changedAt = Date.distantPast
    /// Seconds the pencil takes for one name. New chants are not taken while a name is being written
    /// (WritePustikaView locks them), so there is never more than one name to write at a time.
    static let perName: Double = 1.6
    private var perName: Double { Self.perName }

    private var step: Double { 1 / Double(max(1, goal)) }

    /// How many names are written at this moment, counting the one in progress as a fraction.
    /// Each name is written on its own, easing in and out like a careful hand.
    private func namesShown(at date: Date) -> Double {
        let start: Double = from / step
        let count: Double = max(0, (to - from) / step)
        guard count > 0 else { return to / step }
        let c: Double = min(count, max(0, date.timeIntervalSince(changedAt) / perName))
        let whole: Double = c.rounded(.down)
        let f: Double = c - whole
        return start + whole + f * f * (3 - 2 * f)
    }

    private func shown(at date: Date) -> Double { min(1, namesShown(at: date) * step) }

    private func isWriting(at date: Date) -> Bool {
        to > from && date.timeIntervalSince(changedAt) < (to - from) / step * perName
    }

    private var name: String { layout.words.joined(separator: " ") }

    var body: some View {
        GeometryReader { geo in
            let fontPoints: CGFloat = geo.size.width * layout.fontUnit
            TimelineView(.animation) { timeline in
                let value: Double = shown(at: timeline.date)
                let writing: Bool = isWriting(at: timeline.date)
                ZStack {
                    WritingCanvas(layout: layout, progress: value, time: 0, showPencil: false, fontPoints: fontPoints,
                                  writing: writing)
                    if value < 1 && !layout.placed.isEmpty {
                        let glyphHeight: CGFloat = geo.size.width / 300 * PencilGeometry.bounds.height
                        PencilGlyph(height: glyphHeight)
                            .position(PencilGlyph.center(forTip: tip(value, size: geo.size), height: glyphHeight))
                    }
                }
            }
        }
        .onAppear {
            from = progress
            to = progress
        }
        .onChange(of: progress) { _, newValue in
            let now = Date()
            let current: Double = shown(at: now)
            if newValue < current {                 // a fresh page: no writing backwards
                from = newValue; to = newValue; changedAt = now
                return
            }
            from = current
            to = newValue
            changedAt = now
        }
    }

    private func tip(_ value: Double, size: CGSize) -> CGPoint {
        let total: Int = layout.placed.count
        let position: Double = value * Double(total)
        let done: Int = min(Int(position), total - 1)
        let fraction: CGFloat = CGFloat(position - Double(done))
        let current = layout.placed[done]
        return CGPoint(x: (current.x + current.width * fraction) * size.width,
                       y: current.y * size.height + 0.012 * size.height)
    }
}
