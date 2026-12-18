//
//  JaapCompletionView.swift
//  Sumiran
//  Owner: Harshita · Tap Jaap
//
//  The quiet screen shown when a jaap reaches its goal.
//

import SwiftUI

// MARK: - "Today's Jaap Completed!" screen

struct JaapCompletionView: View {
    let day: Int
    let totalDays: Int
    let addedBead: Bool      // false if today already had a bead
    let isComplete: Bool
    let summary: String
    let onContinue: () -> Void
    let onAgain: () -> Void

    @State private var dropped = false
    @State private var thud = false

    private var titleText: String {
        isComplete ? "Today's Jaap Completed!" : "Today's Jaap Saved"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                titleView
                dayChip
                hero
                bonusChip
                footer
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
        .safeAreaInset(edge: .bottom) { bottomBar }
        .sensoryFeedback(.impact(weight: .heavy, intensity: 0.9), trigger: thud)
        .onAppear { startAnimation() }
    }

    private func startAnimation() {
        guard addedBead else {
            dropped = true
            return
        }
        withAnimation(.spring(response: 0.7, dampingFraction: 0.55).delay(0.15)) {
            dropped = true
        }
        Task {
            try? await Task.sleep(for: .milliseconds(480))   // roughly when the bead lands
            thud = true
        }
    }

    // MARK: Text pieces

    private var titleView: some View {
        Text(titleText)
            .font(.gotu(30))
            .foregroundStyle(JaapTheme.brown)
            .multilineTextAlignment(.center)
            .padding(.top, 24)
    }

    private var dayChip: some View {
        HStack(spacing: 8) {
            RudrakshaBead(diameter: 18, seed: 7)
            Text("Day \(day) of \(totalDays)")
                .font(.gotu(15))
                .foregroundStyle(JaapTheme.brown)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(JaapTheme.card, in: Capsule())
        .overlay(Capsule().stroke(JaapTheme.border, lineWidth: 1))
    }

    @ViewBuilder
    private var bonusChip: some View {
        if addedBead {
            Text("+1 bead")
                .font(.gotu(16))
                .foregroundStyle(JaapTheme.brown)
                .padding(.horizontal, 22)
                .padding(.vertical, 10)
                .background(JaapTheme.card, in: Capsule())
                .overlay(Capsule().stroke(JaapTheme.border, lineWidth: 1))
        }
    }

    private var footer: some View {
        VStack(spacing: 6) {
            Text(summary)
                .font(.gotu(13, relativeTo: .footnote))
                .foregroundStyle(JaapTheme.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 4)
    }

    private var bottomBar: some View {
        VStack(spacing: 6) {
            Button(action: onContinue) {
                HStack(spacing: 8) {
                    Text("Continue Journey")
                    Image(systemName: "arrow.right")
                }
                .font(.gotu(16))
                .foregroundStyle(JaapTheme.onAccent)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(JaapTheme.gold, in: Capsule())
            }
            .buttonStyle(.plain)

            Button("Chant again", action: onAgain)
                .font(.gotu(15))
                .foregroundStyle(JaapTheme.secondary)
                .padding(.vertical, 6)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .background(.ultraThinMaterial)
    }

    // MARK: Hero (bead on a pedestal among lotus flowers)

    private var hero: some View {
        ZStack {
            heroBackdrop
            heroPedestal
            heroFlowers
            heroBead
        }
        .frame(width: 300, height: 290)
    }

    private var heroBackdrop: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(hex: 0xFFC25A).opacity(0.22),
                            Color(hex: 0xFFD99B).opacity(0.06),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 10,
                        endRadius: 150
                    )
                )
                .frame(width: 300, height: 300)

        }
        .offset(y: -10)
    }

    private var heroPedestal: some View {
        ZStack {
            Capsule()
                .fill(stoneGradient(top: 0xE2D0C8, bottom: 0xBFA79E))
                .frame(width: 210, height: 36)
                .offset(y: 112)
            Capsule()
                .fill(stoneGradient(top: 0xEEDFD8, bottom: 0xCDB7AE))
                .frame(width: 160, height: 28)
                .offset(y: 90)
        }
    }

    private func stoneGradient(top: UInt, bottom: UInt) -> LinearGradient {
        LinearGradient(
            colors: [Color(hex: top), Color(hex: bottom)],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    private var heroFlowers: some View {
        ZStack {
            LotusFlower(size: 70).offset(x: -118, y: 88)
            LotusFlower(size: 58).offset(x: -78, y: 112)
            LotusFlower(size: 70).offset(x: 118, y: 88)
            LotusFlower(size: 58).offset(x: 78, y: 112)
            LotusFlower(size: 150).offset(y: 70)
        }
    }

    private var heroBead: some View {
        let beadScale: CGFloat = dropped ? 1 : 0.6
        let beadY: CGFloat = dropped ? -14 : -190
        let beadOpacity: Double = dropped ? 1 : 0

        return RudrakshaBead(diameter: 124, seed: day)
            .shadow(color: Color.black.opacity(0.35), radius: 8, y: 4)
            .scaleEffect(beadScale)
            .offset(y: beadY)
            .opacity(beadOpacity)
    }
}
