//
//  LevelMeter.swift
//  Sumiran
//  Owner: Drashya · Pustika
//
//  A small bar meter that follows the voice level.
//

import SwiftUI

/// A row of bars that rises with the microphone level, so you can see the app is hearing you.
struct LevelMeter: View {
    let level: Double      // 0...1
    let active: Bool

    private let bars = 18

    var body: some View {
        HStack(alignment: .bottom, spacing: 3) {
            ForEach(0..<bars, id: \.self) { i in
                bar(i)
            }
        }
        .frame(height: 30, alignment: .bottom)
        .animation(.easeOut(duration: 0.08), value: level)
        .accessibilityLabel("Microphone level")
    }

    private func bar(_ i: Int) -> some View {
        let threshold: Double = (Double(i) + 1) / Double(bars)
        let lit: Bool = active && level >= threshold * 0.9
        let height: CGFloat = 8 + CGFloat(i) * 1.2
        return RoundedRectangle(cornerRadius: 2)
            .fill(lit ? JaapTheme.gold : JaapTheme.border.opacity(0.6))
            .frame(width: 5, height: height)
    }
}
