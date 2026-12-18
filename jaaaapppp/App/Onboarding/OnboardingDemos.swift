//
//  OnboardingDemos.swift
//  Sumiran
//  Owner: shared: the whole team
//
//  The moving previews shown on the onboarding pages.
//

import SwiftUI

// MARK: - Onboarding pieces

/// Auto Jaap in motion: the words of the mantra light up one by one as if spoken, the count goes up,
/// and the mantra rises softly from it, over a quiet diya.
struct AutoChantDemo: View {
    @State private var start = Date()
    private let beat: Double = 2.6          // seconds per spoken mantra
    private let mantra = MantraOption.all[0]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let elapsed: Double = max(0, timeline.date.timeIntervalSince(start))
            let step: Int = Int(elapsed / beat)
            let within: Double = elapsed / beat - Double(step)
            let spoken: String = heard(within)

            VStack(spacing: 6) {
                RisingMantra(text: mantra.devanagari)
                    .id(step)
                    .frame(height: 44)

                Text("\(step % 108 + 1)")
                    .font(.gotu(64))
                    .monospacedDigit()
                    .foregroundStyle(OnboardingScreen.maroon)
                    .contentTransition(.numericText())
                    .animation(.snappy, value: step)
                Text("of 108")
                    .font(.gotu(15))
                    .foregroundStyle(JaapTheme.secondary)

                FocalDiya(lit: true, level: CGFloat(within < 0.75 ? 0.35 + 0.3 * sin(within * 26) : 0.05))
                    .frame(width: 110, height: 96)

                HStack(spacing: 12) {
                    Image(systemName: "waveform")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(JaapTheme.gold)
                        .symbolEffect(.variableColor.iterative, isActive: true)
                    WordMatchLine(mantra: mantra, heard: spoken, count: step)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(JaapTheme.card.opacity(0.8), in: RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(JaapTheme.border, lineWidth: 1))
                .padding(.horizontal, 28)
                .padding(.top, 6)
            }
            .padding(.top, 8)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Om Namah Shivaya spoken aloud and counted, one by one")
    }

    /// The words "heard" so far in this mantra, as speech recognition would hear them.
    private func heard(_ within: Double) -> String {
        let words: [String] = mantra.name.lowercased().split(separator: " ").map(String.init)
        let shown: Int = min(words.count, Int(within / 0.22))
        return words.prefix(shown).joined(separator: " ")
    }
}

/// Real rudraksha beads moving by themselves, one bead per beat, as if someone is chanting.
/// Beads glide in from the side, grow and glow as they pass the centre, then shrink away: a sense of depth.
struct ChantRhythmDemo: View {
    @State private var start = Date()

    private let spacing: CGFloat = 52
    private let bead: CGFloat = 44
    private let beat: Double = 1.1          // seconds per bead

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 40.0)) { timeline in
            let elapsed: Double = max(0, timeline.date.timeIntervalSince(start))
            let step: Int = Int(elapsed / beat)
            let within: Double = elapsed / beat - Double(step)
            let slide: Double = min(1, within / 0.45)                 // move, then rest
            let eased: Double = slide * slide * (3 - 2 * slide)
            let shift: Double = Double(step) + eased

            VStack(spacing: 14) {
                HStack(spacing: 8) {
                    MalaBeadView(kind: .rudraksha, diameter: 20)
                    Text("\(step % 108 + 1) / 108")
                        .font(.gotu(17))
                        .foregroundStyle(OnboardingScreen.maroon)
                        .monospacedDigit()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(JaapTheme.card, in: Capsule())
                .overlay(Capsule().stroke(JaapTheme.border, lineWidth: 1))
                .padding(.top, 12)

                GeometryReader { geo in
                    let w: CGFloat = geo.size.width
                    let cy: CGFloat = geo.size.height * 0.60
                    let arrived: Double = within < 0.45 ? 0 : (within - 0.45) / 0.55     // 0 → 1 after a bead lands
                    ZStack {
                        Circle()
                            .fill(RadialGradient(colors: [Color(hex: 0xFFC46A).opacity(0.6), Color.clear],
                                                 center: .center, startRadius: 4, endRadius: 72))
                            .frame(width: 150, height: 150)
                            .position(x: w / 2, y: cy)
                        Circle()
                            .stroke(JaapTheme.gold.opacity(0.45 * (1 - arrived)), lineWidth: 1.5)
                            .frame(width: 70, height: 70)
                            .scaleEffect(1 + 0.6 * arrived)
                            .position(x: w / 2, y: cy)
                        ForEach((step - 8)...(step + 8), id: \.self) { id in
                            spacer(slot: Double(id) - shift + 0.5, width: w, cy: cy)
                        }
                        ForEach((step - 8)...(step + 8), id: \.self) { id in
                            beadView(slot: Double(id) - shift, width: w, cy: cy)
                        }
                    }
                }
                .frame(height: 190)

                VStack(spacing: 4) {
                    Text("ॐ नमः शिवाय")
                        .font(.gotu(28))
                        .foregroundStyle(OnboardingScreen.maroon)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(JaapTheme.card, in: RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(JaapTheme.border, lineWidth: 1))
                .padding(.horizontal, 24)

            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("A rudraksha mala moving bead by bead while chanting Om Namah Shivaya")
    }

    /// Depth: 0 at the centre, 1 far to the side.
    private func depth(_ slot: Double) -> Double { min(1, abs(slot) / 5.5) }

    private func point(_ slot: Double, width: CGFloat, cy: CGFloat) -> CGPoint {
        let d: Double = depth(slot)
        let dx: CGFloat = CGFloat(slot) * spacing * CGFloat(1 - 0.18 * d)          // beads bunch up as they recede
        return CGPoint(x: width / 2 + dx, y: cy - 0.0017 * dx * dx)
    }

    private func beadView(slot: Double, width: CGFloat, cy: CGFloat) -> some View {
        let d: Double = depth(slot)
        let centre: Double = max(0, 1 - abs(slot))                                    // 1 exactly at the centre
        return MalaBeadView(kind: .rudraksha, diameter: bead)
            .scaleEffect(CGFloat(1.0 + 0.22 * centre - 0.38 * d))
            .brightness(0.10 * centre - 0.12 * d)
            .shadow(color: Color.black.opacity(0.28 * (1 - d * 0.6)), radius: 3, x: 1, y: 3)
            .opacity(1 - 0.75 * max(0, (abs(slot) - 4.5) / 3))
            .position(point(slot, width: width, cy: cy))
            .zIndex(-abs(slot))
    }

    private func spacer(slot: Double, width: CGFloat, cy: CGFloat) -> some View {
        let d: Double = depth(slot)
        return Circle()
            .fill(Color(hex: 0xA8823E))                        // a small matte brass spacer
            .frame(width: 9, height: 9)
            .scaleEffect(CGFloat(1 - 0.4 * d))
            .opacity(1 - 0.75 * max(0, (abs(slot) - 4.5) / 3))
            .position(point(slot, width: width, cy: cy))
            .zIndex(-abs(slot) - 0.5)
    }
}

/// An open Pustika lying on a surface, tilted back in 3D. The left page is full of राम; on the right page
/// the god's picture comes to life as the name is chanted; then the next picture of the book begins.
struct RevealBookDemo: View {
    @State private var start = Date()
    @State private var pageNumber = 0

    var body: some View {
        VStack(spacing: 14) {
            // one big page of the Pustika book, the god coming to life as the name is chanted
            BookFrame {
                rightPage
            }
            .frame(width: 300, height: 300)
            .padding(.top, 16)

        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("A Pustika page where a picture of the god comes to life as the name is chanted")
    }

    /// The god on this page: the book's pictures, one after another.
    private var pageArt: MantraArt {
        let arts: [MantraArt] = PustikaPicture.pictured
        if arts.isEmpty { return MantraArt.all[0] }
        return arts[pageNumber % arts.count]
    }

    /// The page: the god's picture comes to life, part by part, as the name is written.
    private var rightPage: some View {
        ZStack {
            Color(hex: 0xF8EDD6)
            MantraWritingView(layout: WritingCache.goalLayout(for: pageArt, mantras: 108),
                              startDate: start,
                              onFinished: {
                                  Task {
                                      try? await Task.sleep(for: .seconds(2.8))
                                      withAnimation(.easeInOut(duration: 0.4)) { pageNumber += 1 }
                                      start = Date()           // the next picture of the book
                                  }
                              })
                .aspectRatio(1, contentMode: .fit)
                .padding(6)
                .id(pageNumber)
                .transition(.opacity)
        }
    }

}
