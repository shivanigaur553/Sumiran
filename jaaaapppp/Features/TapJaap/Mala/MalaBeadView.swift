//
//  MalaBeadView.swift
//  Sumiran
//  Owner: Harshita · Tap Jaap
//
//  One real bead of any mala, a short string of beads, and the row for choosing your mala.
//

import SwiftUI

// MARK: - One bead of any mala

/// One bead of any mala, from its picture in Assets (bead_rudraksha, bead_tulsi, bead_chandan …).
struct MalaBeadView: View {
    let kind: MalaKind
    let diameter: CGFloat
    var seed: Int = 0

    var body: some View {
        Image("bead_" + kind.rawValue)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .rotationEffect(.degrees(Double(seed * 47 % 360)))
            .frame(width: diameter, height: diameter)
    }
}

/// A short hanging string of five beads, used to show a mala.
struct MalaPreviewString: View {
    let kind: MalaKind
    var scale: CGFloat = 1

    var body: some View {
        ZStack {
            Rectangle()
                .fill(Color(hex: 0xAA7048))
                .frame(width: 1.6 * scale)
            VStack(spacing: 2 * scale) {
                ForEach(Array([14, 18, 26, 18, 14].enumerated()), id: \.offset) { index, size in
                    MalaBeadView(kind: kind, diameter: CGFloat(size) * scale, seed: index + 3)
                }
            }
        }
        .frame(height: 100 * scale)
    }
}

/// The mala you chant with, chosen from a native menu (used on "Choose Practice Mode").
/// Only unlocked malas are offered; the rest unlock as the tree grows (see Your malas).
struct MalaPickerRow: View {
    let days: Int
    @Binding var malaRaw: String
    /// Not read here: it makes this view redraw when Developer mode unlocks every mala.
    @AppStorage(MalaKind.unlockAllKey) private var unlockAll = false

    var body: some View {
        let current: MalaKind = MalaKind.usable(malaRaw, days: days)
        let open: [MalaKind] = MalaKind.allCases.filter { $0.isUnlocked(days: days) }
        HStack(spacing: 12) {
            MalaBeadView(kind: current, diameter: 26, seed: 2)
                .shadow(color: Color.black.opacity(0.18), radius: 2, x: 1, y: 2)
            Text(current.name)
                .font(.gotu(16))
                .foregroundStyle(JaapTheme.brown)
            Spacer()
            Picker("Mala", selection: Binding(get: { current.rawValue }, set: { malaRaw = $0 })) {
                ForEach(open) { kind in
                    Text(kind.name).tag(kind.rawValue)
                }
            }
            .pickerStyle(.menu)
            .tint(JaapTheme.gold)
            .labelsHidden()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(JaapTheme.card.opacity(0.85), in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(JaapTheme.border, lineWidth: 1))
        .sensoryFeedback(.selection, trigger: malaRaw)
    }
}

#Preview("Your malas") {
    MalaCollectionView(store: JaapStore())
}
