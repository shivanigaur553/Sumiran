//
//  AutoJaapView.swift
//  Sumiran
//  Owner: Nikita · Auto Jaap
//
//  Auto Jaap: chant aloud and every spoken mantra is counted.
//

import SwiftUI

// MARK: - Auto Jaap screen

/// Chant aloud and the app counts: only spoken mantras count, there is no tapping. A header with ✕, the
/// mantra and count in one pill (both chosen there), the live count over a quiet diya whose flame follows
/// your voice (each counted mantra rises softly above the count), the words as they are heard, and the
/// controls at the bottom: Stop, Start · Pause · Resume, and Reset.
struct AutoJaapView: View {
    @ObservedObject var store: JaapStore
    var onClose: (() -> Void)? = nil
    @StateObject private var speech = MantraSpeechCounter()

    @State private var mantra = MantraOption.all[0]
    @State private var target = 54
    @State private var startedAt = Date()
    @State private var sessionSaved = false
    /// Stopped by hand before the goal: the session is saved and the screen rests until "Chant again".
    @State private var ended = false
    /// When each mantra was counted, for the rhythm line.
    @State private var chantTimes: [Date] = []
    /// The mantras rising above the count, one for each mantra just heard.
    @State private var rising: [Int] = []

    /// The usual counts, plus the one set on the Jaap tab if it is a custom count.
    private var targets: [Int] {
        let usual: [Int] = [11, 21, 27, 54, 108]
        return usual.contains(target) ? usual : (usual + [target]).sorted()
    }

    init(store: JaapStore, mantra: MantraOption = MantraOption.all[0], target: Int = 54, onClose: (() -> Void)? = nil) {
        self.store = store
        self.onClose = onClose
        _mantra = State(initialValue: mantra)
        _target = State(initialValue: target)
    }

    private enum Phase { case ready, listening, paused, done }

    private var phase: Phase {
        if speech.isListening { return .listening }
        if speech.completed || ended { return .done }
        return speech.count > 0 ? .paused : .ready
    }

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 20)
                .padding(.top, 8)

            mantraPill
                .padding(.top, 14)

            Spacer(minLength: 8)
            focal
            Spacer(minLength: 8)

            listeningBar
                .padding(.horizontal, 20)

            if let error = speech.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.gotu(13, relativeTo: .footnote))
                    .foregroundStyle(JaapTheme.danger)
                    .multilineTextAlignment(.leading)
                    .padding(.horizontal, 24)
                    .padding(.top, 10)
            }

            controls
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(warmBackdrop.ignoresSafeArea())
        .preferredColorScheme(.light)
        .firstTimeGuide(.auto)
        .onChange(of: speech.completed) { _, done in
            if done { saveIfNeeded() }
        }
        .sensoryFeedback(.impact(flexibility: .soft), trigger: speech.count)
        .onChange(of: speech.count) { old, new in
            if new > old {
                chantTimes.append(Date())
                if chantTimes.count > 14 { chantTimes.removeFirst(chantTimes.count - 14) }
                if new >= target { AppSound.complete() } else { AppSound.bead() }
                rising.append(new)
                Task {
                    try? await Task.sleep(for: .seconds(1.8))
                    rising.removeAll { $0 == new }
                }
            } else if new == 0 {
                chantTimes = []
                rising = []
            }
        }
        .onDisappear {
            if speech.isListening { speech.stop() }
            saveIfNeeded()
        }
    }

    /// Warm cream, a little deeper at the bottom, with the lamp's light where the count sits.
    private var warmBackdrop: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0xF8F0E8), Color(hex: 0xF1E2D6), Color(hex: 0xE9D3C6)],
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Color(hex: 0xF6C98A).opacity(phase == .listening ? 0.30 : 0.16), .clear],
                           center: UnitPoint(x: 0.5, y: 0.48), startRadius: 0, endRadius: 300)
                .animation(.easeInOut(duration: 0.8), value: phase == .listening)
        }
    }

    // MARK: Header

    private var header: some View {
        HStack {
            Text("Auto Jaap")
                .font(.gotu(20))
                .foregroundStyle(JaapTheme.brown)
            Spacer()
            if let onClose {
                CloseCircleButton(action: onClose)
            }
        }
        .frame(height: 44)
    }

    /// The mantra and how many times, both chosen inside this one menu.
    private var mantraPill: some View {
        Menu {
            Picker("Mantra", selection: $mantra) {
                ForEach(MantraOption.all) { item in
                    Text("\(item.name) · \(item.deity)").tag(item)
                }
            }
            .pickerStyle(.inline)

            Picker("Count", selection: $target) {
                ForEach(targets, id: \.self) { value in
                    Text("\(value) times").tag(value)
                }
            }
            .pickerStyle(.menu)
        } label: {
            HStack(spacing: 10) {
                Text(mantra.devanagari)
                    .font(.gotu(17))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text("·").foregroundStyle(JaapTheme.secondary)
                Text("\(target)")
                    .font(.gotu(15))
                    .monospacedDigit()
                    .foregroundStyle(JaapTheme.gold)
                Image(systemName: "chevron.down")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(JaapTheme.secondary)
            }
            .foregroundStyle(JaapTheme.brown)
            .padding(.horizontal, 16)
            .frame(height: 42)
            .glassEffect(.regular.tint(JaapTheme.card.opacity(0.5)).interactive(), in: .capsule)
            .overlay(Capsule().stroke(JaapTheme.border.opacity(0.7), lineWidth: 0.5))
        }
        .disabled(phase == .listening || phase == .paused)
        .opacity(phase == .listening || phase == .paused ? 0.75 : 1)
        .sensoryFeedback(.selection, trigger: target)
        .accessibilityLabel("\(mantra.name), \(target) times")
    }

    // MARK: Focal: the count over a diya

    private var focal: some View {
        VStack(spacing: 6) {
            // the mantra just heard, rising softly out of the count
            ZStack {
                ForEach(rising, id: \.self) { id in
                    RisingMantra(text: mantra.devanagari)
                        .id(id)
                }
            }
            .frame(height: 44)
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                Text("\(speech.count)")
                    .font(.gotu(76))
                    .monospacedDigit()
                    .foregroundStyle(JaapTheme.brown)
                    .contentTransition(.numericText())
                    .animation(.snappy, value: speech.count)
                    .keyframeAnimator(initialValue: 1.0, trigger: speech.count) { content, value in
                        content.scaleEffect(value)
                    } keyframes: { _ in
                        SpringKeyframe(1.08, duration: 0.1)
                        SpringKeyframe(1.0, duration: 0.35)
                    }
                Text("of \(target)")
                    .font(.gotu(16, relativeTo: .subheadline))
                    .foregroundStyle(JaapTheme.secondary)
            }

            // gentle pacing: a thin line that fills toward the goal
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(JaapTheme.border.opacity(0.6))
                    Capsule().fill(JaapTheme.gold)
                        .frame(width: geo.size.width * CGFloat(min(speech.count, target)) / CGFloat(max(target, 1)))
                }
            }
            .frame(width: 140, height: 3)
            .animation(.easeInOut(duration: 0.5), value: speech.count)
            .padding(.top, 6)

            FocalDiya(lit: phase == .listening || phase == .done, level: CGFloat(min(1, speech.level)))
                .frame(width: 120, height: 110)

            // your rhythm: one dot for each mantra, spaced by the time between them
            RhythmLine(times: chantTimes)
                .frame(width: 200, height: 18)
                .opacity(chantTimes.isEmpty ? 0 : 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(speech.count) of \(target)")
    }

    // MARK: Listening bar

    private var listeningBar: some View {
        HStack(spacing: 12) {
            Image(systemName: phase == .listening ? "waveform" : "mic")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(phase == .listening ? JaapTheme.gold : JaapTheme.secondary)
                .symbolEffect(.variableColor.iterative, isActive: phase == .listening)
                .frame(width: 22)
            // the mantra's words light up as your voice reaches them
            WordMatchLine(mantra: mantra, heard: speech.heardText, count: speech.count)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .glassEffect(.regular.tint(JaapTheme.card.opacity(0.45)), in: .rect(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(JaapTheme.border.opacity(0.7), lineWidth: 0.5))
    }

    // MARK: Controls

    private var controls: some View {
        GlassEffectContainer(spacing: 16) {
            HStack(spacing: 16) {
                roundButton("stop.fill", label: "Stop") { stopAndSave() }
                    .disabled(!(phase == .listening || phase == .paused) || speech.count == 0)

                Button(action: primaryAction) {
                    Label(primaryTitle, systemImage: primaryIcon)
                        .font(.gotu(17))
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
                .tint(JaapTheme.gold)
                .foregroundStyle(JaapTheme.onAccent)

                roundButton("arrow.counterclockwise", label: "Reset") {
                    speech.reset()
                    ended = false
                    sessionSaved = false
                }
                .disabled(speech.count == 0 && !speech.isListening)
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: phase == .listening)
    }

    private func roundButton(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(JaapTheme.brown)
            .frame(width: 40, height: 40)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .accessibilityLabel(label)
    }

    private var primaryTitle: String {
        switch phase {
        case .ready: "Start"
        case .listening: "Pause"
        case .paused: "Resume"
        case .done: "Chant again"
        }
    }

    private var primaryIcon: String {
        switch phase {
        case .ready: "mic.fill"
        case .listening: "pause.fill"
        case .paused: "play.fill"
        case .done: "arrow.clockwise"
        }
    }

    private func primaryAction() {
        switch phase {
        case .ready:
            begin()
        case .listening:
            speech.stop()
        case .paused:
            speech.resume()
        case .done:
            speech.reset()
            begin()
        }
    }

    private func begin() {
        ended = false
        sessionSaved = false
        startedAt = Date()
        speech.start(phrase: mantra.name, target: target)
    }

    // MARK: Saving

    private func stopAndSave() {
        speech.stop()
        saveIfNeeded()
        ended = speech.count > 0
    }

    private func saveIfNeeded() {
        guard speech.count > 0, !sessionSaved else { return }
        sessionSaved = true
        store.save(JaapSession(
            mantra: mantra.name,
            count: min(speech.count, target),
            target: target,
            mode: "Auto Jaap",
            date: Date(),
            duration: Int(Date().timeIntervalSince(startedAt))
        ))
    }
}

#Preview {
    AutoJaapView(store: JaapStore(), onClose: {})
}
