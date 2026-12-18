//
//  ContentView.swift
//  Sumiran
//  Owner: shared: the whole team
//
//  The first view: splash screen, then onboarding (first launch only), then the tabs.
//

import SwiftUI

struct ContentView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var showSplash = true

    var body: some View {
        Group {
            if showSplash {
                SplashScreen {
                    withAnimation(.easeInOut(duration: 0.5)) { showSplash = false }
                }
                .transition(.opacity)
            } else if hasCompletedOnboarding {
                MainTabView()
            } else {
                OnboardingScreen { hasCompletedOnboarding = true }
            }
        }
        .preferredColorScheme(.light)
    }
}

// MARK: - Splash: a lotus blooms on a calm pond

/// Ripples spread on the water, a pink lotus opens layer by layer around its golden centre,
/// and the name appears. About three seconds; a tap skips it. With Reduce Motion on, the lotus is shown open.
struct SplashScreen: View {
    var onDone: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var open = false
    @State private var showCenter = false
    @State private var showTitle = false
    @State private var showTagline = false
    @State private var ripple = false
    @State private var bloomTick = 0
    @State private var finished = false

    private let backPetals: [Double] = [-78, -50, -22, 22, 50, 78]
    private let middlePetals: [Double] = [-52, -26, 0, 26, 52]
    private let frontPetals: [Double] = [-18, 18]

    var body: some View {
        ZStack {
            JaapTheme.backdrop.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                ZStack {
                    water.offset(y: 38)
                    lotus.offset(y: 30)
                }
                .frame(height: 320)

                VStack(spacing: 8) {
                    Text("Sumiran")
                        .font(.gotu(42))
                        .foregroundStyle(JaapTheme.brown)
                        .opacity(showTitle ? 1 : 0)
                        .offset(y: showTitle ? 0 : 14)
                    Text("A peaceful journey within")
                        .font(.gotu(15))
                        .foregroundStyle(JaapTheme.secondary)
                        .opacity(showTagline ? 1 : 0)
                        .offset(y: showTagline ? 0 : 8)
                }
                .padding(.top, 18)

                Spacer()
                Spacer()
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .sensoryFeedback(.impact(weight: .light), trigger: bloomTick)
        .task { await play() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Sumiran. A peaceful journey within.")
    }

    // MARK: Pieces

    private var water: some View {
        ZStack {
            Ellipse()
                .fill(Color(hex: 0xA9C6CC).opacity(0.5))
                .frame(width: 250, height: 44)
            ForEach(0..<2, id: \.self) { i in
                Ellipse()
                    .stroke(Color(hex: 0x8FB0B6).opacity(0.6), lineWidth: 1)
                    .frame(width: 200, height: 34)
                    .scaleEffect(ripple ? 1.6 : 0.6)
                    .opacity(ripple ? 0 : 0.8)
                    .animation(reduceMotion ? nil : .easeOut(duration: 2.2).repeatForever(autoreverses: false).delay(Double(i) * 1.1),
                               value: ripple)
            }
        }
    }

    private var lotus: some View {
        ZStack {
            ForEach(Array(backPetals.enumerated()), id: \.offset) { _, angle in
                petal(angle: angle, width: 52, height: 118,
                      colors: [Color(hex: 0xFBE0EA), Color(hex: 0xF2A9C4)], delay: 0)
            }
            ForEach(Array(middlePetals.enumerated()), id: \.offset) { _, angle in
                petal(angle: angle, width: 56, height: 128,
                      colors: [Color(hex: 0xF7C6D8), Color(hex: 0xEC8FB2)], delay: 0.15)
            }
            Circle()
                .fill(RadialGradient(colors: [Color(hex: 0xFFE08A), JaapTheme.gold],
                                     center: .center, startRadius: 1, endRadius: 15))
                .frame(width: 26, height: 26)
                .scaleEffect(showCenter ? 1 : 0.2)
                .opacity(showCenter ? 1 : 0)
                .offset(y: -38)          // the golden heart, half hidden by the front petals
            ForEach(Array(frontPetals.enumerated()), id: \.offset) { _, angle in
                petal(angle: angle, width: 58, height: 108,
                      colors: [Color(hex: 0xF2A9C4), Color(hex: 0xE07AA2)], delay: 0.3)
            }
        }
    }

    /// One petal, pivoting at its base. Closed it stands upright and narrow; open it fans out to its angle.
    private func petal(angle: Double, width: CGFloat, height: CGFloat, colors: [Color], delay: Double) -> some View {
        LotusPetalShape()
            .fill(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom))
            .overlay(LotusPetalShape().stroke(Color.white.opacity(0.5), lineWidth: 1))
            .frame(width: width, height: height)
            .scaleEffect(x: open ? 1 : 0.55, y: open ? 1 : 0.8, anchor: .bottom)
            .rotationEffect(.degrees(open ? angle : angle * 0.08), anchor: .bottom)
            .offset(y: -height / 2)
            .animation(reduceMotion ? nil : .spring(response: 1.1, dampingFraction: 0.72).delay(delay), value: open)
    }

    // MARK: The sequence

    private func play() async {
        if reduceMotion {
            open = true
            showCenter = true
            showTitle = true
            showTagline = true
            try? await Task.sleep(for: .seconds(1.2))
            finish()
            return
        }
        ripple = true
        try? await Task.sleep(for: .milliseconds(250))
        open = true                                         // petals spring open, back layer first
        try? await Task.sleep(for: .milliseconds(950))
        withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { showCenter = true }
        bloomTick += 1                                      // a gentle haptic as it blooms
        try? await Task.sleep(for: .milliseconds(300))
        withAnimation(.easeOut(duration: 0.6)) { showTitle = true }
        try? await Task.sleep(for: .milliseconds(350))
        withAnimation(.easeOut(duration: 0.6)) { showTagline = true }
        try? await Task.sleep(for: .milliseconds(1300))
        finish()
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        onDone()
    }
}

#Preview { ContentView() }

#Preview("Splash") {
    SplashScreen()
}
