//
//  FirstTimeGuide.swift
//  Sumiran
//  Owner: shared: the whole team (agree changes together)
//
//  The short guide shown the first time each kind of jaap opens (.firstTimeGuide(_:)).
//

import SwiftUI

enum JaapGuide: String, CaseIterable {
    case mala, tap, auto, pustika

    var storageKey: String { "guide.seen." + rawValue }

    /// One short line for each step.
    var steps: [String] {
        switch self {
        case .mala: ["Swipe down to move one bead", "The mala completes at your goal"]
        case .tap: ["Tap once for each chant", "It completes at your goal"]
        case .auto: ["Start, then chant aloud", "Only spoken mantras are counted"]
        case .pustika: ["Tap the mic and chant the name", "Each chant writes it into the picture"]
        }
    }
}

extension View {
    /// Shows the guide over this screen the first time it opens.
    func firstTimeGuide(_ guide: JaapGuide) -> some View {
        modifier(FirstTimeGuide(guide: guide))
    }
}

private struct FirstTimeGuide: ViewModifier {
    let guide: JaapGuide
    @AppStorage private var seen: Bool

    init(guide: JaapGuide) {
        self.guide = guide
        _seen = AppStorage(wrappedValue: false, guide.storageKey)
    }

    func body(content: Content) -> some View {
        content.overlay {
            if !seen {
                GuideOverlay(guide: guide) {
                    withAnimation(.easeOut(duration: 0.3)) { seen = true }
                }
                .transition(.opacity)
            }
        }
    }
}

private struct GuideOverlay: View {
    let guide: JaapGuide
    let onDone: () -> Void
    @State private var step = 0

    var body: some View {
        ZStack {
            Color.black.opacity(0.62).ignoresSafeArea()
                .onTapGesture { next() }

            VStack(spacing: 28) {
                Spacer()
                GuideAnimation(guide: guide, step: step)
                    .frame(width: 220, height: 220)
                    .id(step)
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))

                Text(guide.steps[step])
                    .font(.gotu(22))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .id("text\(step)")
                    .transition(.opacity)

                HStack(spacing: 8) {
                    ForEach(0..<guide.steps.count, id: \.self) { i in
                        Capsule()
                            .fill(i == step ? JaapTheme.gold : Color.white.opacity(0.35))
                            .frame(width: i == step ? 22 : 8, height: 8)
                    }
                }
                Spacer()
                Button(action: next) {
                    Text(step + 1 < guide.steps.count ? "Next" : "Begin")
                        .font(.gotu(18))
                        .foregroundStyle(JaapTheme.onAccent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(JaapTheme.gold, in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 40)
                .padding(.bottom, 30)
            }
        }
        .sensoryFeedback(.selection, trigger: step)
    }

    private func next() {
        if step + 1 < guide.steps.count {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { step += 1 }
        } else {
            onDone()
        }
    }
}

/// The moving picture for each step: a hand swiping beads, a finger tapping, a mic with sound, a pencil writing.
private struct GuideAnimation: View {
    let guide: JaapGuide
    let step: Int

    var body: some View {
        TimelineView(.animation) { timeline in
            let t: Double = timeline.date.timeIntervalSinceReferenceDate
            let phase: Double = (t / 1.6).truncatingRemainder(dividingBy: 1)       // repeats every 1.6 s
            ZStack {
                Circle().fill(Color.white.opacity(0.08))
                if step == 0 {
                    first(phase)
                } else {
                    goal(phase)
                }
            }
        }
    }

    @ViewBuilder
    private func first(_ p: Double) -> some View {
        switch guide {
        case .mala:
            // three beads slide down with the thumb
            let slide = CGFloat(min(1, p / 0.7))
            ZStack {
                Rectangle().fill(Color(hex: 0xE8A317)).frame(width: 3, height: 200)
                ForEach(-2..<3, id: \.self) { i in
                    MalaBeadView(kind: .rudraksha, diameter: i == 0 ? 58 : 40)
                        .offset(y: CGFloat(i) * 52 + slide * 52)
                        .opacity(1 - abs(Double(i) + Double(slide)) * 0.28)
                }
                Image(systemName: "hand.point.up.left.fill")
                    .font(.system(size: 54))
                    .foregroundStyle(.white)
                    .offset(x: 52, y: -30 + slide * 70)
                    .opacity(p < 0.85 ? 1 : 0)
            }
            .clipShape(Circle())
        case .tap:
            let press: Bool = p < 0.18
            ZStack {
                Circle().stroke(JaapTheme.gold.opacity(1 - p), lineWidth: 3)
                    .frame(width: 60 + 120 * p, height: 60 + 120 * p)
                Image(systemName: "hand.point.up.left.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.white)
                    .scaleEffect(press ? 0.85 : 1)
                    .offset(x: 18, y: 30)
            }
        case .auto, .pustika:
            ZStack {
                ForEach(0..<3, id: \.self) { k in
                    let f = (p + Double(k) / 3).truncatingRemainder(dividingBy: 1)
                    Circle().stroke(JaapTheme.gold.opacity(1 - f), lineWidth: 3)
                        .frame(width: 80 + 120 * f, height: 80 + 120 * f)
                }
                Circle().fill(JaapTheme.gold).frame(width: 84, height: 84)
                Image(systemName: "mic.fill").font(.system(size: 38)).foregroundStyle(.white)
            }
        }
    }

    @ViewBuilder
    private func goal(_ p: Double) -> some View {
        switch guide {
        case .pustika:
            // a pencil writing a line of the name
            let w = CGFloat(min(1, p / 0.8))
            ZStack(alignment: .leading) {
                Text("राम राम राम")
                    .font(.gotu(30))
                    .foregroundStyle(.white)
                    .mask(alignment: .leading) { Rectangle().frame(width: 190 * w) }
                Image(systemName: "pencil")
                    .font(.system(size: 40))
                    .foregroundStyle(JaapTheme.gold)
                    .offset(x: 190 * w - 10, y: -22)
            }
            .frame(width: 190, alignment: .leading)
        case .auto:
            Text("\(Int(p * 11))")
                .font(.gotu(80))
                .monospacedDigit()
                .foregroundStyle(.white)
                .contentTransition(.numericText())
        default:
            // a ring filling up to the goal, then a gentle glow
            ZStack {
                Circle().stroke(Color.white.opacity(0.2), lineWidth: 10)
                Circle().trim(from: 0, to: min(1, p / 0.8))
                    .stroke(JaapTheme.gold, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("🙏").font(.system(size: 54)).opacity(p > 0.8 ? 1 : 0.25)
            }
            .padding(30)
        }
    }
}
