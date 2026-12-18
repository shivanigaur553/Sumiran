//
//  BeadPainting.swift
//  Sumiran
//  Owner: Harshita · Tap Jaap
//
//  The real Rudraksha bead (from the bead_rudraksha picture) and how often a milestone bead comes.
//

import SwiftUI

// MARK: - Milestones

/// Spacing of the "marker" beads, which also get a stronger haptic.
/// A full 108-bead mala has one every 27 beads; shorter targets get roughly four.
func malaMilestoneStep(for target: Int) -> Int {
    if target >= 54 { return 27 }
    return max(target / 4, 5)
}

// MARK: - Rudraksha bead

/// One Rudraksha bead, turned a little differently for each `seed` so a row of them never looks copied.
struct RudrakshaBead: View {
    let diameter: CGFloat
    var seed: Int = 0

    var body: some View {
        Image("bead_rudraksha")
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .rotationEffect(.degrees(Double(seed * 47 % 360)))
            .frame(width: diameter, height: diameter)
    }
}
