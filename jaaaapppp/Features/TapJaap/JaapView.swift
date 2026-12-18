//
//  JaapView.swift
//  Sumiran
//  Owner: Harshita · Tap Jaap
//
//  Tap Jaap: swipe the hanging mala, one bead per mantra, in the chosen style.
//

import SwiftUI
import UIKit

// MARK: - The Jaap tab

struct JaapView: View {
    @ObservedObject var store: JaapStore
    /// Closes Tap Jaap (it opens full screen from Home or "Choose Practice Mode", where the mantra and count are chosen).
    var onClose: (() -> Void)? = nil
    @Environment(\.scenePhase) private var scenePhase

    @AppStorage("jaap.style") private var styleRaw = JaapStyle.normal.rawValue
    @AppStorage("jaap.mantra") private var mantraName = MantraOption.all[0].name
    @AppStorage("jaap.useCustom") private var useCustom = false
    @AppStorage("jaap.customText") private var customText = ""
    @AppStorage("jaap.target") private var target = 108
    /// Shown when someone tries to change the style in the middle of a mala.
    @State private var lockedNote = false
    @State private var lockedTaps = 0
    @AppStorage(MalaKind.storageKey) private var malaRaw = MalaKind.rudraksha.rawValue

    // the sitting in progress (saved automatically, see saveSession)
    @State private var sessionCount = 0
    @State private var sessionStart: Date?
    @State private var idleTask: Task<Void, Never>?

    @State private var pressed = false
    @State private var pull: CGFloat = 0          // how far the finger has pulled the mala down
    @State private var celebration: Celebration?

    private struct Celebration: Identifiable {
        let id = UUID()
        let summary: String
        let isComplete: Bool
        let addedBead: Bool
    }

    private struct SavedSitting {
        let count: Int
        let seconds: Int
        let addedBead: Bool
    }

    // MARK: Settings in use

    private var style: JaapStyle { JaapStyle(rawValue: styleRaw) ?? .normal }
    private var malaKind: MalaKind { MalaKind.usable(malaRaw, days: store.daysPracticed) }

    private var trimmedCustom: String {
        customText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var activeMantra: MantraOption {
        if useCustom && !trimmedCustom.isEmpty {
            return MantraOption(name: trimmedCustom, deity: "Custom mantra", devanagari: trimmedCustom)
        }
        return MantraOption.all.first(where: { $0.name == mantraName }) ?? MantraOption.all[0]
    }

    private var safeTarget: Int { max(target, 1) }
    private var progress: Double { Double(sessionCount) / Double(safeTarget) }

    // MARK: Body

    var body: some View {
        sessionView
        .fullScreenCover(item: $celebration) { item in
            ZStack {
                JaapTheme.backdrop.ignoresSafeArea()
                JaapCompletionView(
                    day: min(max(store.daysPracticed, 1), RudrakshaTree.totalDays),
                    totalDays: RudrakshaTree.totalDays,
                    addedBead: item.addedBead,
                    isComplete: item.isComplete,
                    summary: item.summary,
                    onContinue: {
                        celebration = nil
                        onClose?()                  // back to where Tap Jaap was opened
                    },
                    onAgain: { celebration = nil }  // stay on the mala for another round
                )
            }
            .preferredColorScheme(.light)
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            MalaHaptics.shared.prepare()
        }
        .onDisappear {
            _ = saveSession()
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { _ = saveSession() }
        }
    }

    /// Closes Tap Jaap. Anything chanted so far is saved.
    private func endSession() {
        _ = saveSession()
        onClose?()
    }

    // MARK: The mala

    private var sessionView: some View {
        ZStack {
            moodBackdrop.ignoresSafeArea()
                .animation(.easeInOut(duration: 0.5), value: style)

            // the practice fills the whole screen; the controls float lightly over it
            artwork
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea(edges: .bottom)

            VStack(spacing: 0) {
                header
                    .padding(.top, 8)
                    .padding(.bottom, 36)
                    .frame(maxWidth: .infinity)
                    .background(edgeFade(top: true).allowsHitTesting(false))
                Spacer(minLength: 0)
                counter
                    .padding(.top, 34)
                    .padding(.bottom, 2)
                    .frame(maxWidth: .infinity)
                    .background(edgeFade(top: false).allowsHitTesting(false))
            }
        }
        .overlay(alignment: .top) {
            if lockedNote {
                Label("Finish this mala first to change it.", systemImage: "lock.fill")
                    .font(.gotu(13))
                    .foregroundStyle(JaapTheme.onAccent)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(JaapTheme.gold, in: Capsule())
                    .padding(.horizontal, 24)
                    .padding(.top, 150)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .sensoryFeedback(.warning, trigger: lockedTaps)
        .overlay {
            // the first time: how to use this mala
            if style == .normal { Color.clear.firstTimeGuide(.mala) } else { Color.clear.firstTimeGuide(.tap) }
        }
        .overlay(alignment: .topLeading) {
            Button {
                endSession()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(JaapTheme.brown)
                    .frame(width: 42, height: 42)
                    .background(JaapTheme.card, in: Circle())
                    .overlay(Circle().stroke(JaapTheme.border, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .padding(.leading, 16)
            .padding(.top, 8)
            .accessibilityLabel("Back to choose mala and mantra")
        }
    }

    // MARK: Locked while chanting

    /// Once the first bead is counted, the mala, style, mantra and goal stay as they are until you finish.
    private var inProgress: Bool { sessionCount > 0 }

    private func showLockedNote() {
        lockedTaps += 1
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { lockedNote = true }
        let shownAt: Int = lockedTaps
        Task {
            try? await Task.sleep(for: .seconds(2.4))
            if shownAt == lockedTaps {
                withAnimation(.easeOut(duration: 0.3)) { lockedNote = false }
            }
        }
    }

    // MARK: Header: greeting and the mantra pill

    /// Everything in view: the mantra (a quick menu) and the four mala styles as chips.
    private var header: some View {
        VStack(spacing: 10) {
            // the mantra being chanted, for reference only: it is chosen before starting
            Text(activeMantra.devanagari)
                .font(.gotu(17))
                .foregroundStyle(JaapTheme.brown)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 60)   // stays clear of the back arrow
                .frame(minHeight: 34)

            styleChips
                .padding(.horizontal, 16)
        }
        .frame(maxWidth: .infinity)
    }

    private func styleLabel(_ item: JaapStyle) -> String {
        switch item {
        case .normal: "Mala"
        case .lotus: "Lotus"
        case .mandala: "Mandala"
        }
    }

    /// The style, as a native segmented control. Mid-mala it stays put (a short note says so).
    private var styleChips: some View {
        Picker("Style", selection: Binding(
            get: { style },
            set: { item in
                if inProgress && item != style {
                    showLockedNote()                 // the style stays until this mala is finished
                } else {
                    withAnimation(.easeInOut(duration: 0.25)) { styleRaw = item.rawValue }
                }
            }
        )) {
            ForEach(JaapStyle.allCases) { item in
                Text(styleLabel(item)).tag(item)
            }
        }
        .pickerStyle(.segmented)
    }

    // MARK: The tap surface

    private var artwork: some View {
        ZStack {
            if style == .normal {
                HangingMala(count: sessionCount, kind: malaKind, target: safeTarget, pull: pull)
            } else {
                styleArt
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { if style != .normal { tap() } }
        .gesture(malaSwipe)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(style == .normal ? "Mala. Swipe down to move one bead" : "Tap to count one repetition")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { tap() }
    }

    /// Like a real mala: pull the beads down towards you with your thumb, one bead per swipe.
    private var malaSwipe: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                guard style == .normal else { return }
                pull = max(0, min(value.translation.height, 70))
            }
            .onEnded { value in
                guard style == .normal else { return }
                let moved: CGFloat = max(value.translation.height, value.predictedEndTranslation.height)
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { pull = 0 }
                if moved > 45 { tap() }
            }
    }

    private var styleArt: some View {
        GeometryReader { geo in
            let side: CGFloat = min(geo.size.width, geo.size.height)
            ZStack { styleVisual }
                .frame(width: 300, height: 300)
                .scaleEffect(side / 300)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
    }

    @ViewBuilder
    private var styleVisual: some View {
        switch style {
        case .normal:
            EmptyView()
        case .lotus:
            LotusVisual(progress: progress)
        case .mandala:
            DiyaMandala(count: sessionCount, target: safeTarget,
                        centre: activeMantra.devanagari.split(separator: " ").first.map(String.init) ?? "ॐ")
        }
    }

    // MARK: The count

    private var counter: some View {
        VStack(spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(sessionCount)")
                    .font(.gotu(68))
                    .monospacedDigit()
                    .foregroundStyle(JaapTheme.brown)
                    .contentTransition(.numericText())
                    .animation(.snappy, value: sessionCount)
                    .keyframeAnimator(initialValue: 1.0, trigger: sessionCount) { content, value in
                        content.scaleEffect(value)
                    } keyframes: { _ in
                        SpringKeyframe(1.14, duration: 0.1)
                        SpringKeyframe(1.0, duration: 0.35, spring: .bouncy)
                    }
                Text("/ \(safeTarget)")
                    .font(.gotu(34))
                    .foregroundStyle(JaapTheme.secondary)
            }
        }
    }

    /// Each style has its own quiet mood: a sandal-lit shrine for the mala, a still temple pond for the lotus,
    /// and a swept courtyard floor for the rangoli.
    private var moodBackdrop: LinearGradient {
        let colours: [Color]
        switch style {
        case .lotus: colours = [Color(hex: 0xF4F1EC), Color(hex: 0xE8EEEA), Color(hex: 0xDCE6E2)]       // still temple pond
        case .mandala: colours = [Color(hex: 0xF8EEE6), Color(hex: 0xF1DFD3), Color(hex: 0xE9D0C2)]     // swept courtyard floor
        default: colours = [Color(hex: 0xFBF4EC), Color(hex: 0xF6E8DC), Color(hex: 0xEFDCCD)]           // sandal-lit shrine
        }
        return LinearGradient(colors: colours, startPoint: .top, endPoint: .bottom)
    }

    /// A soft fade of the background behind the floating controls, so they stay readable over the practice.
    private func edgeFade(top: Bool) -> some View {
        let colour: Color = style == .lotus ? Color(hex: 0xF4F1EC) : style == .mandala ? Color(hex: 0xF3E4DA) : Color(hex: 0xF8F0E8)
        // solid behind the controls themselves, then a short soft edge into the scene
        return LinearGradient(stops: [.init(color: colour, location: 0),
                                      .init(color: colour, location: 0.68),
                                      .init(color: colour.opacity(0), location: 1)],
                              startPoint: top ? .top : .bottom, endPoint: top ? .bottom : .top)
            .ignoresSafeArea()
    }

    // MARK: Counting

    private func tap() {
        guard celebration == nil, sessionCount < safeTarget else { return }
        if sessionStart == nil { sessionStart = Date() }

        withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
            sessionCount += 1
            pressed = true
        }
        playTapHaptic()
        scheduleIdleSave()

        Task {
            try? await Task.sleep(for: .milliseconds(110))
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { pressed = false }
        }

        if sessionCount >= safeTarget {
            Task {
                try? await Task.sleep(for: .seconds(1.3))
                if sessionCount >= safeTarget { finish() }
            }
        }
    }

    /// Every bead clicks; every quarter of the goal knocks twice; the goal rumbles.
    private func playTapHaptic() {
        if sessionCount >= safeTarget {
            MalaHaptics.shared.complete()
        } else if sessionCount % malaMilestoneStep(for: safeTarget) == 0 {
            MalaHaptics.shared.milestone()
        } else {
            MalaHaptics.shared.bead()
        }
    }

    // MARK: Saving

    /// Saves the sitting in progress (if any) to the history and starts a fresh count.
    @discardableResult
    private func saveSession() -> SavedSitting? {
        guard sessionCount > 0 else { return nil }
        let counted: Int = sessionCount
        let seconds: Int = Int(Date().timeIntervalSince(sessionStart ?? Date()))
        let first: Bool = store.todayCount == 0       // the first sitting of the day grows the tree

        store.save(JaapSession(
            mantra: activeMantra.name,
            count: counted,
            target: safeTarget,
            mode: style.shortName,
            date: Date(),
            duration: seconds
        ))

        sessionCount = 0
        sessionStart = nil
        idleTask?.cancel()
        return SavedSitting(count: counted, seconds: seconds, addedBead: first)
    }

    /// Saves and shows the "Today's Jaap Saved" screen.
    private func finish() {
        guard let saved = saveSession() else { return }
        let time: String = "\(saved.seconds / 60)m \(saved.seconds % 60)s"
        celebration = Celebration(
            summary: "\(saved.count) of \(safeTarget) · \(activeMantra.name) · \(time)",
            isComplete: saved.count >= safeTarget,
            addedBead: saved.addedBead
        )
    }

    /// If nothing is tapped for five minutes, the sitting is saved so a count is never lost.
    private func scheduleIdleSave() {
        idleTask?.cancel()
        idleTask = Task {
            try? await Task.sleep(for: .seconds(300))
            if !Task.isCancelled { _ = saveSession() }
        }
    }
}

#Preview {
    JaapView(store: JaapStore(), onClose: {})
}
