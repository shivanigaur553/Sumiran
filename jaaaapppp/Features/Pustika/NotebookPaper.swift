//
//  NotebookPaper.swift
//  Sumiran
//  Owner: Drashya · Pustika
//
//  The notebook paper behind the Pustika (ruled lines, margin, spiral) and the empty page.
//

import SwiftUI

// MARK: - Paper look

extension View {
    /// A page from a child's notebook: ruled lines, a red margin, spiral rings along the top.
    func paperStyle() -> some View {
        self
            .padding(.top, 18)
            .padding([.horizontal, .bottom], 10)
            .background(NotebookPaper())
            .overlay(alignment: .top) { NotebookSpiral().offset(y: -8) }
            .shadow(color: Color.black.opacity(0.12), radius: 8, x: 1, y: 4)
    }
}

/// Notebook paper (the ruled lines are drawn with the writing, so the words sit on them).
struct NotebookPaper: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(LinearGradient(colors: [Color(hex: 0xF8EDD6), Color(hex: 0xF0E0C0)], startPoint: .top, endPoint: .bottom))
            RoundedRectangle(cornerRadius: 10).stroke(Color(hex: 0xE4D6BC), lineWidth: 1)
        }
    }
}

/// The ruled lines, red margin and "॥ श्री ॥" of a notebook page, matching the layout's lines.
struct NotebookRules: View {
    let layout: WritingLayout
    let fontPoints: CGFloat

    var body: some View {
        Canvas { context, size in
            let w: CGFloat = size.width
            let h: CGFloat = size.height
            var y: CGFloat = layout.ruleStart
            while y < 0.985 {
                var line = Path()
                line.move(to: CGPoint(x: 0.03 * w, y: y * h))
                line.addLine(to: CGPoint(x: 0.97 * w, y: y * h))
                context.stroke(line, with: .color(Color(hex: 0x9EC3E2).opacity(0.55)), lineWidth: 0.8)
                y += layout.ruleGap
            }
            var margin = Path()
            margin.move(to: CGPoint(x: 0.10 * w, y: 0.02 * h))
            margin.addLine(to: CGPoint(x: 0.10 * w, y: 0.99 * h))
            context.stroke(margin, with: .color(Color(hex: 0xE58C8C).opacity(0.65)), lineWidth: 1)
            if let header = layout.header {
                let text = Text(header)
                    .font(.gotu(max(10, fontPoints * 1.05)))
                    .foregroundStyle(Color(hex: 0xD6621C))
                context.draw(text, at: CGPoint(x: 0.54 * w, y: 0.065 * h), anchor: .center)
            }
        }
        .allowsHitTesting(false)
    }
}

/// Metal spiral rings along the top of the notebook.
struct NotebookSpiral: View {
    var body: some View {
        GeometryReader { geo in
            let count: Int = max(6, Int(geo.size.width / 22))
            HStack(spacing: 0) {
                ForEach(0..<count, id: \.self) { _ in
                    ZStack {
                        Circle().fill(Color(hex: 0x6E625A).opacity(0.85)).frame(width: 5, height: 5).offset(y: 6)
                        Capsule()
                            .stroke(LinearGradient(colors: [Color(hex: 0xD8D4CE), Color(hex: 0x8F8880)],
                                                   startPoint: .top, endPoint: .bottom), lineWidth: 2.2)
                            .frame(width: 8, height: 16)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 10)
        }
        .frame(height: 18)
        .allowsHitTesting(false)
    }
}

/// Small preview of a saved page, for the Pustika grid.
struct PustikaThumbnail: View {
    let page: PustikaPage

    var body: some View {
        MantraWritingView(layout: WritingCache.layout(forPage: page))
            .aspectRatio(1, contentMode: .fit)
            .paperStyle()
    }
}

// MARK: - The "new page" screen: listen or tap, then watch the pencil write

struct IdlePaper: View {
    let isListening: Bool
    @State private var pulse = false

    var body: some View {
        ZStack {
            if isListening { rings }
            pencil
            VStack {
                Spacer()
                Text(isListening ? "Listening…" : "Say a mantra, or tap one below")
                    .font(.gotu(15))
                    .foregroundStyle(JaapTheme.secondary)
                    .padding(.bottom, 14)
            }
        }
        .onAppear { pulse = true }
    }

    private var rings: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .stroke(JaapTheme.gold.opacity(0.5), lineWidth: 2)
                    .frame(width: 90, height: 90)
                    .scaleEffect(pulse ? 3.0 : 0.6)
                    .opacity(pulse ? 0 : 0.8)
                    .animation(.easeOut(duration: 1.8).repeatForever(autoreverses: false).delay(Double(i) * 0.6), value: pulse)
            }
        }
    }

    private var pencil: some View {
        GeometryReader { geo in
            TimelineView(.animation) { timeline in
                let t: Double = timeline.date.timeIntervalSinceReferenceDate
                let bob: CGFloat = CGFloat(sin(t * 3)) * 4
                let scale: CGFloat = geo.size.width / 300 * 1.7
                let glyphHeight: CGFloat = scale * PencilGeometry.bounds.height
                let tip = CGPoint(x: geo.size.width * 0.42, y: geo.size.height * 0.62 + bob)
                PencilGlyph(height: glyphHeight)
                    .position(PencilGlyph.center(forTip: tip, height: glyphHeight))
            }
        }
    }
}
