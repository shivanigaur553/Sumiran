//
//  AutoJaapFeedback.swift
//  Sumiran
//  Owner: Nikita · Auto Jaap
//
//  Auto Jaap's live feedback: the rising mantra, the diya, the heard words and the rhythm line.
//

import SwiftUI

/// The mantra just heard: it appears out of the count and drifts up, fading as it goes.
struct RisingMantra: View {
    let text: String
    @State private var risen = false

    var body: some View {
        Text(text)
            .font(.gotu(18))
            .foregroundStyle(JaapTheme.gold)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .keyframeAnimator(initialValue: RiseValues(), trigger: risen) { content, v in
                content
                    .offset(y: v.y)
                    .opacity(v.opacity)
                    .scaleEffect(v.scale)
            } keyframes: { _ in
                KeyframeTrack(\.y) {
                    CubicKeyframe(18, duration: 0.01)
                    CubicKeyframe(-26, duration: 1.6)
                }
                KeyframeTrack(\.opacity) {
                    LinearKeyframe(0, duration: 0.01)
                    LinearKeyframe(1, duration: 0.3)
                    LinearKeyframe(1, duration: 0.6)
                    LinearKeyframe(0, duration: 0.7)
                }
                KeyframeTrack(\.scale) {
                    CubicKeyframe(0.9, duration: 0.01)
                    CubicKeyframe(1.0, duration: 0.4)
                }
            }
            .onAppear { risen = true }
            .accessibilityHidden(true)
    }
}

struct RiseValues {
    var y: CGFloat = 18
    var opacity: Double = 0
    var scale: CGFloat = 0.9
}

/// One clay diya, the warm focus of Auto Jaap: unlit while resting, and while you chant its flame
/// flickers and its glow grows a little with your voice.
struct FocalDiya: View {
    let lit: Bool
    let level: CGFloat

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !lit)) { timeline in
            let t: Double = timeline.date.timeIntervalSinceReferenceDate
            Canvas { c, size in
                let p = CGPoint(x: size.width / 2, y: size.height * 0.78)
                let s: CGFloat = size.width * 0.36
                if lit {
                    let r: CGFloat = s * (1.4 + level * 0.5)
                    c.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - s * 0.6 - r, width: r * 2, height: r * 2)),
                           with: .radialGradient(Gradient(colors: [Color(hex: 0xFFB347).opacity(0.22 + Double(level) * 0.18), .clear]),
                                                 center: CGPoint(x: p.x, y: p.y - s * 0.6), startRadius: 0, endRadius: r))
                }
                DiyaPainter.diya(&c, at: p, size: s * (lit ? 1 + level * 0.12 : 1), lit: lit, time: t, seed: 0.4)
            }
        }
        .animation(.easeOut(duration: 0.15), value: level)
        .accessibilityHidden(true)
    }
}

// MARK: - Live feedback

/// The mantra's words in a row. Each word lights up in kumkum as it is heard, and the whole line glows
/// briefly when a full mantra is counted.
struct WordMatchLine: View {
    let mantra: MantraOption
    let heard: String
    let count: Int

    /// Each written word with its spoken (roman) form, when the two line up word for word.
    private var words: [(shown: String, spoken: String)] {
        let roman: [String] = mantra.name.split(separator: " ").map { String($0).lowercased() }
        let devanagari: [String] = mantra.devanagari.split(separator: " ").map(String.init)
        if roman.count == devanagari.count { return Array(zip(devanagari, roman)) }
        return roman.map { ($0.capitalized, $0) }
    }

    /// Words heard in the last moments of speech.
    private func isHeard(_ spoken: String) -> Bool {
        let recent: String = String(heard.lowercased().suffix(60))
        let key: String = String(spoken.prefix(4))
        return !key.isEmpty && (recent.contains(key) || heard.contains(spoken))
    }

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Array(words.enumerated()), id: \.offset) { _, word in
                let lit: Bool = isHeard(word.spoken)
                Text(word.shown)
                    .font(.gotu(18))
                    .foregroundStyle(lit ? JaapTheme.onAccent : JaapTheme.brown)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(lit ? JaapTheme.gold : JaapTheme.card, in: Capsule())
                    .overlay(Capsule().stroke(lit ? JaapTheme.gold : JaapTheme.border, lineWidth: 1))
                    .animation(.easeOut(duration: 0.2), value: lit)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .keyframeAnimator(initialValue: 1.0, trigger: count) { content, value in
            content.scaleEffect(value)
        } keyframes: { _ in
            SpringKeyframe(1.06, duration: 0.12)
            SpringKeyframe(1.0, duration: 0.3)
        }
        .accessibilityHidden(true)
    }
}

/// A quiet line of dots, one for each recent mantra, placed by when it was counted: evenly spaced dots mean
/// a steady rhythm. The newest dot is in kumkum.
struct RhythmLine: View {
    let times: [Date]

    var body: some View {
        Canvas { c, size in
            var base = Path()
            base.move(to: CGPoint(x: 0, y: size.height / 2)); base.addLine(to: CGPoint(x: size.width, y: size.height / 2))
            c.stroke(base, with: .color(JaapTheme.border), lineWidth: 1)
            guard let last = times.last, let first = times.first else { return }
            let span: Double = max(8, last.timeIntervalSince(first))
            for (i, t) in times.enumerated() {
                let f: Double = 1 - last.timeIntervalSince(t) / span
                let x: CGFloat = 8 + CGFloat(f) * (size.width - 16)
                let newest: Bool = i == times.count - 1
                let r: CGFloat = newest ? 5 : 3.5
                c.fill(Path(ellipseIn: CGRect(x: x - r, y: size.height / 2 - r, width: r * 2, height: r * 2)),
                       with: .color(newest ? JaapTheme.gold : JaapTheme.accent.opacity(0.35 + 0.6 * f)))
            }
        }
        .animation(.easeOut(duration: 0.3), value: times.count)
        .accessibilityHidden(true)
    }
}
