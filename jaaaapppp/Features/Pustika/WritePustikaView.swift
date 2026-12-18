//
//  WritePustikaView.swift
//  Sumiran
//  Owner: Drashya · Pustika
//
//  Writing a Pustika page: each chant writes the god's name once inside the picture.
//

import SwiftUI

struct WritePustikaView: View {
    /// The picture chosen in the book.
    var initialArt: MantraArt? = nil
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: JaapStore
    /// true when shown inside the Jaap tab: no ✕, and saving starts a fresh page instead of closing.
    var embedded: Bool = false
    @StateObject private var counter = MantraSpeechCounter()
    @StateObject private var chosen = ChantedArt()

    @AppStorage("pustika.goal") private var goal = 108
    // the mantra chosen on "Choose Practice Mode": the page starts with its god
    @AppStorage("jaap.mantra") private var chosenMantraName = MantraOption.all[0].name
    @AppStorage("jaap.useCustom") private var chosenIsCustom = false
    @AppStorage("jaap.customText") private var chosenCustomText = ""

    /// Names written on the page. One chant (spoken or tapped) writes one name; while a name is still being
    /// written, new chants are not taken, so names never stack up or write over each other.
    @State private var written = 0
    /// Until when the pencil is busy with the current name.
    @State private var writingUntil = Date.distantPast
    @State private var replayStart: Date?
    @State private var startedAt = Date()
    @State private var customText = ""
    @State private var savedNote = false
    @State private var showBook = false
    @FocusState private var customFocused: Bool

    private let goals = [27, 54, 108]

    // MARK: State

    private var art: MantraArt? { chosen.art }

    private var chants: Int { min(goal, written) }

    private var finished: Bool { art != nil && chants >= goal }

    private var layout: WritingLayout? {
        guard let art else { return nil }
        return WritingCache.goalLayout(for: art, mantras: goal)
    }

    private var progress: Double {
        guard art != nil, goal > 0 else { return 0 }
        return min(1, Double(chants) / Double(goal))
    }

    // MARK: Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    Text("Pustika")
                        .font(.gotu(26))
                        .foregroundStyle(JaapTheme.brown)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    paper
                    statusView
                    micButton
                    writeOnceButton
                    goalPicker
                    saveControls
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(JaapTheme.backdrop.ignoresSafeArea())
            .onAppear {
                if let initialArt, chosen.art == nil { select(initialArt) }
            }
            .sheet(isPresented: $showBook) {
                PictureBookSheet { item in
                    select(item)
                    showBook = false
                }
            }
            .toolbar {
                if !embedded {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                        }
                        .tint(JaapTheme.brown)
                        .accessibilityLabel("Close")
                    }
                }
            }
            .onAppear { preselectChosenMantra() }
            .onDisappear { counter.stop() }
            .onChange(of: counter.count) { old, new in
                if new > old { takeChant() }          // one heard chant, one name
            }
            .onChange(of: finished) { _, done in
                if done { counter.stop() }
            }
            .firstTimeGuide(.pustika)
            .sensoryFeedback(.impact(weight: .light), trigger: chants)
            .sensoryFeedback(.success, trigger: finished)
        }
        .preferredColorScheme(.light)
    }

    // MARK: Paper

    private var paper: some View {
        ZStack {
            if let replayStart, let layout {
                MantraWritingView(layout: layout, startDate: replayStart, onFinished: { self.replayStart = nil })
            } else if art != nil, let layout {
                ChantWritingView(layout: layout, progress: progress, goal: goal)
            } else {
                IdlePaper(isListening: counter.isListening)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .paperStyle()
        .sensoryFeedback(.success, trigger: finished)
    }

    // MARK: Status

    private var statusView: some View {
        VStack(spacing: 6) {
            if savedNote {
                Label("Saved to your Pustika", systemImage: "checkmark.circle.fill")
                    .font(.gotu(15, relativeTo: .subheadline))
                    .foregroundStyle(JaapTheme.gold)
            }
            if let art {
                Text(finished ? "Complete" : "\(chants) / \(goal)")
                    .font(.gotu(17, relativeTo: .headline))
                    .foregroundStyle(JaapTheme.brown)
                    .contentTransition(.numericText())
                    .animation(.snappy, value: chants)
            }
            if counter.isListening {
                LevelMeter(level: Double(counter.level), active: true)
                Text(counter.heardText.isEmpty
                     ? "Listening…"
                     : "“\(counter.heardText)”")
                    .font(.gotu(15, relativeTo: .subheadline))
                    .foregroundStyle(JaapTheme.secondary)
                    .lineLimit(2)
            }
            if let error = counter.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.gotu(13, relativeTo: .footnote))
                    .foregroundStyle(JaapTheme.danger)
            }
        }
        .multilineTextAlignment(.center)
    }

    // MARK: Controls

    private var micButton: some View {
        Button {
            if counter.isListening {
                counter.stop()
            } else {
                startListening()
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: counter.isListening ? "stop.fill" : "mic.fill")
                Text(counter.isListening ? "Stop listening" : (art == nil ? "Say the mantra" : "Chant to write"))
            }
            .font(.gotu(16))
            .foregroundStyle(JaapTheme.onAccent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(JaapTheme.gold, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(finished)
        .opacity(finished ? 0.5 : 1)
    }

    @ViewBuilder
    private var writeOnceButton: some View {
        if art != nil && !finished {
            Button {
                writeOnce()
            } label: {
                Label("Write once", systemImage: "pencil")
                    .font(.gotu(15))
                    .foregroundStyle(JaapTheme.brown)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(JaapTheme.card, in: Capsule())
                    .overlay(Capsule().stroke(JaapTheme.border, lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
    }

    private var goalPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("COMPLETE THE PICTURE IN")
                .font(.gotu(11))
                .tracking(1.5)
                .foregroundStyle(JaapTheme.secondary)
            Picker("Chants", selection: $goal) {
                ForEach(goals, id: \.self) { value in
                    Text("\(value) chants").tag(value)
                }
            }
            .pickerStyle(.segmented)
            .disabled(chants > 0)                 // the goal is fixed once writing has begun
            .opacity(chants > 0 ? 0.55 : 1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var saveControls: some View {
        if finished {
            VStack(spacing: 8) {
                GoldButton(title: "Save to my Pustika") { save() }
                Button("Watch it being written") { replayStart = Date() }
                    .foregroundStyle(JaapTheme.secondary)
            }
        }
    }

    // MARK: Actions

    /// Chooses the god (chip or typed mantra). Changing god starts a fresh page.
    private func select(_ item: MantraArt) {
        customFocused = false
        guard art?.id != item.id || art?.words != item.words else { return }
        counter.reset()
        written = 0
        writingUntil = .distantPast
        replayStart = nil
        chosen.art = item
        startedAt = Date()
    }

    private func useCustom() {
        guard let custom = MantraArt.custom(customText) else { return }
        select(custom)
    }

    private func startListening() {
        guard !finished else { return }
        counter.reset()                          // what is already written stays on the page
        replayStart = nil
        if chosen.art == nil { startedAt = Date() }

        let lock: ChantedArt = chosen
        counter.countIn = { text in
            if lock.art == nil { lock.art = MantraArt.match(text) }   // the first chant picks the god
            guard let art = lock.art else { return 0 }
            return ChantCounting.count(in: text, for: art)
        }
        counter.start(phrase: chosen.art?.title ?? "", target: 100_000)   // the page itself decides when it is full
    }

    private func writeOnce() {
        takeChant()
    }

    /// Writes one name, unless the pencil is still writing the last one: then this chant is not taken.
    private func takeChant() {
        let now = Date()
        guard art != nil, !finished, now >= writingUntil else { return }
        written += 1
        writingUntil = now.addingTimeInterval(ChantWritingView.perName + 0.1)
    }

    private func save() {
        guard let art else { return }
        let mantraText: String = art.words.joined(separator: " ")
        let seconds: Int = max(1, Int(Date().timeIntervalSince(startedAt)))
        counter.stop()

        store.addPage(PustikaPage(deity: art.deity, mantra: mantraText, date: Date(), goal: goal))

        // Writing a mantra is jaap too (likhit jaap): it counts toward today's total, the streak and the history.
        store.save(JaapSession(mantra: mantraText, count: chants, target: goal,
                               mode: "Pustika", date: Date(), duration: seconds))
        if embedded {
            startNewPage()
            savedNote = true
            Task {
                try? await Task.sleep(for: .seconds(3))
                savedNote = false
            }
        } else {
            dismiss()
        }
    }

    /// Starts the page with the god of the mantra chosen on "Choose Practice Mode".
    private func preselectChosenMantra() {
        guard chosen.art == nil, chants == 0 else { return }
        let typed: String = chosenCustomText.trimmingCharacters(in: .whitespacesAndNewlines)
        if chosenIsCustom && !typed.isEmpty {
            chosen.art = MantraArt.custom(typed)
        } else if let option = MantraOption.all.first(where: { $0.name == chosenMantraName }) {
            chosen.art = MantraArt.all.first(where: { $0.deity == option.deity })
        }
        startedAt = Date()
    }

    /// A clean page, ready for the next god.
    private func startNewPage() {
        counter.reset()
        written = 0
        writingUntil = .distantPast
        replayStart = nil
        chosen.art = nil
        customText = ""
        startedAt = Date()
    }
}

// MARK: - Previews (open this file, then the Canvas, to see the pencil screens)

#Preview("Pencil waits") {
    IdlePaper(isListening: false)
        .aspectRatio(1, contentMode: .fit)
        .paperStyle()
        .padding(20)
        .background(JaapTheme.backdrop)
}

#Preview("Listening") {
    IdlePaper(isListening: true)
        .aspectRatio(1, contentMode: .fit)
        .paperStyle()
        .padding(20)
        .background(JaapTheme.backdrop)
}

#Preview("Writing Ram") {
    MantraWritingView(layout: WritingCache.layout(for: MantraArt.all[0]), startDate: Date())
        .aspectRatio(1, contentMode: .fit)
        .paperStyle()
        .padding(20)
        .background(JaapTheme.backdrop)
}

#Preview("Chanting Ram: 40 of 108") {
    ChantWritingView(layout: WritingCache.goalLayout(for: MantraArt.all[0], mantras: 108), progress: 40.0 / 108)
        .aspectRatio(1, contentMode: .fit)
        .paperStyle()
        .padding(20)
        .background(JaapTheme.backdrop)
}
