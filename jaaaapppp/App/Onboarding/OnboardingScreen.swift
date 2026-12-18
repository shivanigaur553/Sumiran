//
//  OnboardingScreen.swift
//  Sumiran
//  Owner: shared: the whole team
//
//  First-launch onboarding: Tap Jaap, Auto Jaap, Pustika, your name and your first mala.
//

import SwiftUI

// MARK: - Onboarding

struct OnboardingScreen: View {
    let onFinish: () -> Void

    @AppStorage("userName") private var userName = ""
    @AppStorage(MalaKind.starterKey) private var starterRaw = MalaKind.rudraksha.rawValue
    @AppStorage(MalaKind.storageKey) private var malaRaw = MalaKind.rudraksha.rawValue
    @AppStorage("jaap.target") private var dailyGoal = 108
    @State private var page = 0
    @State private var nameInput = ""
    @FocusState private var nameFocused: Bool

    private let lastPage = 4
    private let namePage = 3
    private let malaPage = 4
    static let maroon = JaapTheme.brown            // titles
    static let ink = Color(hex: 0x6B1F1F)          // writing on paper

    private var firstMala: MalaKind { MalaKind(rawValue: starterRaw) ?? .rudraksha }
    private var trimmedName: String { nameInput.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var titles: [String] {
        [
            "Chant at Your Own Rhythm",
            "Chant Aloud",
            "Write the Name, Make the Picture",
            "What shall we call you?",
            trimmedName.isEmpty ? "Choose your first mala" : "\(trimmedName), choose your first mala"
        ]
    }

    private let subtitles = [
        "Every mantra moves one bead.",
        "Every mantra you speak is counted.",
        "Each chant writes the name into the picture.",
        "",
        ""
    ]

    private let buttons = ["Continue", "Continue", "Start Your Pustika", "Continue", "Begin my jaap"]

    var body: some View {
        ZStack {
            background

            VStack(spacing: 0) {
                topBar

                Text(titles[page])
                    .font(.gotu(page == malaPage ? 26 : 32))
                    .foregroundStyle(Self.maroon)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 28)
                    .padding(.top, 10)
                    .id("title\(page)")

                if !subtitles[page].isEmpty {
                    Text(subtitles[page])
                        .font(.gotu(15))
                        .foregroundStyle(JaapTheme.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                        .padding(.top, 8)
                }

                content
                    .frame(maxHeight: .infinity)
                    .id(page)
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                            removal: .move(edge: .leading).combined(with: .opacity)))

                Button {
                    next()
                } label: {
                    Text(buttons[page])
                        .font(.gotu(17))
                        .foregroundStyle(JaapTheme.onAccent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(JaapTheme.gold, in: Capsule())
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: page)
        .sensoryFeedback(.selection, trigger: page)
        .onAppear {
            nameInput = userName
            MalaHaptics.shared.prepare()
        }
    }

    // MARK: Pieces

    private var background: some View {
        JaapTheme.backdrop
            .ignoresSafeArea()
    }

    private var topBar: some View {
        ZStack {
            HStack(spacing: 8) {
                ForEach(0...lastPage, id: \.self) { index in
                    Capsule()
                        .fill(page == index ? JaapTheme.gold : JaapTheme.border)
                        .frame(width: page == index ? 22 : 8, height: 8)
                }
            }
            HStack {
                if page > 0 {
                    Button {
                        back()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(JaapTheme.secondary)
                            .frame(width: 40, height: 40)
                    }
                    .accessibilityLabel("Back")
                }
                Spacer()
                if page < namePage {
                    Button("Skip") { finish(saveName: false) }
                        .font(.gotu(17))
                        .foregroundStyle(JaapTheme.gold)
                }
            }
        }
        .frame(height: 44)
        .padding(.horizontal, 20)
        .padding(.top, 6)
    }

    @ViewBuilder
    private var content: some View {
        switch page {
        case 0:
            ChantRhythmDemo()
        case 1:
            AutoChantDemo()
        case 2:
            RevealBookDemo()
        case 3:
            VStack(spacing: 0) {
                Spacer(minLength: 8)
                initialBadge
                Text(trimmedName.isEmpty ? "Namaste 🙏" : "Namaste, \(trimmedName) 🙏")
                    .font(.gotu(22))
                    .foregroundStyle(JaapTheme.gold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.top, 14)
                    .animation(.easeOut(duration: 0.2), value: trimmedName)
                nameField
                goalChoices
                Spacer(minLength: 8)
            }
        default:
            VStack(spacing: 0) {
                malaList
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
                Spacer(minLength: 6)
            }
        }
    }

    /// The first letter of your name, changing as you type.
    private var initialBadge: some View {
        let letter: String = trimmedName.first.map { String($0).uppercased() } ?? "ॐ"
        return ZStack {
            Circle().fill(JaapTheme.card).frame(width: 160, height: 160)
            Circle().stroke(JaapTheme.border, lineWidth: 1).frame(width: 138, height: 138)
            Text(letter)
                .font(.gotu(66))
                .foregroundStyle(JaapTheme.gold)
                .id(letter)
                .transition(.scale(scale: 0.6).combined(with: .opacity))
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: letter)
    }

    /// The six malas, each with a real bead and its meaning.
    private var malaList: some View {
        VStack(spacing: 4) {
            ForEach(MalaKind.allCases) { kind in
                let chosen: Bool = kind == firstMala
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                        starterRaw = kind.rawValue
                        malaRaw = kind.rawValue
                    }
                    MalaHaptics.shared.bead()
                } label: {
                    HStack(spacing: 14) {
                        MalaBeadView(kind: kind, diameter: chosen ? 52 : 42)
                            .shadow(color: Color.black.opacity(chosen ? 0.28 : 0.16), radius: chosen ? 6 : 3, x: 1, y: 3)
                            .frame(width: 56, height: 56)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(kind.name)
                                .font(.gotu(chosen ? 18 : 16))
                                .foregroundStyle(JaapTheme.brown)
                            Text(kind.meaning)
                                .font(.gotu(13))
                                .foregroundStyle(JaapTheme.secondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        Spacer(minLength: 4)
                        if chosen {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(JaapTheme.gold)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background {
                        if chosen {
                            RoundedRectangle(cornerRadius: 16)
                                .fill(JaapTheme.card)
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(JaapTheme.gold.opacity(0.6), lineWidth: 1))
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(kind.name): \(kind.meaning)")
                .accessibilityAddTraits(chosen ? [.isSelected] : [])
            }
        }
    }

    private var nameField: some View {
        TextField("Your name", text: $nameInput)
            .focused($nameFocused)
            .textContentType(.givenName)
            .submitLabel(.done)
            .multilineTextAlignment(.center)
            .font(.gotu(20))
            .foregroundStyle(JaapTheme.brown)
            .padding(14)
            .background(JaapTheme.card, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(JaapTheme.border, lineWidth: 1))
            .padding(.horizontal, 50)
            .padding(.top, 18)
            .onSubmit { nameFocused = false }
    }

    /// Daily goal: becomes the default target for Tap Jaap.
    private var goalChoices: some View {
        VStack(spacing: 8) {
            Text("DAILY GOAL")
                .font(.gotu(11))
                .tracking(1.5)
                .foregroundStyle(JaapTheme.secondary)
            Picker("Daily goal", selection: $dailyGoal) {
                ForEach([11, 27, 54, 108], id: \.self) { value in
                    Text("\(value)").tag(value)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 40)
            .sensoryFeedback(.selection, trigger: dailyGoal)
        }
        .padding(.top, 16)
    }

    // MARK: Moving between pages

    private func next() {
        nameFocused = false
        if page < lastPage {
            page += 1
        } else {
            finish(saveName: true)
        }
    }

    private func back() {
        nameFocused = false
        if page > 0 { page -= 1 }
    }

    private func finish(saveName: Bool) {
        if saveName {
            userName = trimmedName
        }
        onFinish()
    }
}

#Preview("Onboarding") {
    OnboardingScreen { }
}
