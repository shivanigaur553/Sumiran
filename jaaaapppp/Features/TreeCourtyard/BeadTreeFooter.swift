//
//  BeadTreeFooter.swift
//  Sumiran
//  Owner: Shivani · Tree & Courtyard
//
//  Under the courtyard tree on Home: one short glass capsule with the beads so far and the days to the
//  tree's next stage, so the tree gets nearly all the space.
//

import SwiftUI

struct BeadTreeFooter: View {
    /// Completed sessions: one bead each.
    let sessions: Int
    /// When set, the 108 beads are being strung into a mala right now.
    var harvestStart: Date? = nil

    private var harvesting: Bool { harvestStart != nil }
    private var beads: Int { harvesting ? BeadTree.perMala : BeadTree.beads(sessions: sessions) }

    /// Beads (one completed jaap a day) until the tree reaches its next stage: sprout 7, sapling 21,
    /// growing tree 51, full tree 108. nil once only the full tree is left.
    private var daysToNextStage: Int? {
        guard let next = [7, 21, 51].first(where: { $0 > beads }) else { return nil }
        return next - beads
    }

    private var daysToFull: Int { max(0, BeadTree.perMala - beads) }

    /// One short line: beads so far, and the days to the tree's next change.
    private var line: String {
        if harvesting { return "Stringing your mala" }
        if let next = daysToNextStage { return "\(beads)/\(BeadTree.perMala) · next stage in \(next) day\(next == 1 ? "" : "s")" }
        return daysToFull == 0 ? "\(beads)/\(BeadTree.perMala) · full today" : "\(beads)/\(BeadTree.perMala) · full in \(daysToFull) days"
    }

    var body: some View {
        Label(line, systemImage: "leaf")
            .font(.gotu(13))
            .foregroundStyle(JaapTheme.brown)
            .labelStyle(.titleAndIcon)
            .lineLimit(1)
            .monospacedDigit()
            .contentTransition(.numericText())
            .padding(.horizontal, 14)
            .frame(height: 32)
            .glassEffect(.regular.tint(JaapTheme.card.opacity(0.7)), in: .capsule)
            .overlay(Capsule().stroke(JaapTheme.border.opacity(0.7), lineWidth: 0.5))
            .frame(maxWidth: .infinity)               // centred under the tree
            .animation(.easeOut(duration: 0.4), value: beads)
            .accessibilityLabel(harvesting ? "Stringing your mala"
                                           : "\(beads) of 108 beads. " + (daysToNextStage.map { "Next stage in \($0) days" } ?? "Full tree in \(daysToFull) days"))
    }
}

#Preview {
    BeadTreeFooter(sessions: 108 * 2 + 54)
        .padding()
        .background(Color(hex: 0xC9845E))
}
