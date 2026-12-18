//
//  MantraSpeechCounter.swift
//  Sumiran
//  Owner: Nikita · Auto Jaap
//
//  Listens through the microphone and counts each mantra spoken aloud (Auto Jaap and Pustika).
//

import Foundation
import Combine
import Speech
import AVFoundation

@MainActor
final class MantraSpeechCounter: ObservableObject {
    @Published var isListening = false
    @Published var completed = false
    @Published var count = 0
    @Published var heardText = ""
    @Published var statusText = ""
    @Published var errorMessage: String?
    @Published var level: Float = 0

    /// How to count repetitions in what was heard. Nil means Auto Jaap's own rule (the mantra's
    /// sound skeleton). The Pustika sets its own rule, which also works out which god was chanted.
    var countIn: (@MainActor (String) -> Int)?

    /// A new engine is made every time listening starts, so its format always matches the microphone.
    private var audioEngine: AVAudioEngine?
    private var tapFormat: AVAudioFormat?
    /// The engine that was just stopped, kept alive for a moment while the audio thread finishes.
    private var retiredEngine: AVAudioEngine?
    private var recognizer: SFSpeechRecognizer?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?

    private var phrase = ""
    private var targetSkeleton = ""
    private var target = Int.max
    private var wantsListening = false
    private var bankedCount = 0
    private var segmentCount = 0
    private var segmentID = 0
    private var segmentStartedAt = Date()
    private var failureStreak = 0
    private var peakLevel: Float = 0
    private var lastLevelUpdate = Date.distantPast
    private var lastError: String?

    // MARK: Public

    func start(phrase: String, target: Int) {
        guard !isListening, !wantsListening else { return }
        errorMessage = nil
        completed = false
        count = 0
        bankedCount = 0
        segmentCount = 0
        failureStreak = 0
        level = 0
        peakLevel = 0
        lastError = nil
        heardText = ""
        self.phrase = phrase
        self.target = target
        targetSkeleton = Self.skeleton(phrase)

        if let missing = SpeechSupport.missingPermissionText {
            errorMessage = missing
            return
        }

        Task {
            if let problem = await SpeechSupport.requestPermissions() {
                errorMessage = problem
                return
            }
            begin()
        }
    }

    func stop() {
        finishListening(completed: false)
    }

    /// Listens again after a pause, carrying on from the count so far.
    func resume() {
        guard !isListening, !wantsListening, !completed, count < target else { return }
        errorMessage = nil
        bankedCount = count
        segmentCount = 0
        failureStreak = 0
        peakLevel = 0
        lastError = nil
        heardText = ""

        if let missing = SpeechSupport.missingPermissionText {
            errorMessage = missing
            return
        }
        Task {
            if let problem = await SpeechSupport.requestPermissions() {
                errorMessage = problem
                return
            }
            begin()
        }
    }

    func reset() {
        finishListening(completed: false)
        count = 0
        bankedCount = 0
        segmentCount = 0
        heardText = ""
        errorMessage = nil
        completed = false
        statusText = ""
    }

    // MARK: Permissions

    // (permissions are asked in SpeechSupport.requestPermissions, in AudioSupport.swift)

    // MARK: Engine

    private func begin() {
        recognizer = SpeechSupport.makeRecognizer()
        guard let recognizer, recognizer.isAvailable else {
            errorMessage = "Speech recognition isn't available right now. Check your internet connection, and that Dictation is on in Settings ▸ General ▸ Keyboard."
            return
        }

        AmbientMusic.shared.micActive = true      // the music rests while the microphone listens
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: [.duckOthers])
            try? session.setAllowHapticsAndSystemSoundsDuringRecording(true)   // keep bead haptics alive while listening
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let engine = AVAudioEngine()
            let format = engine.inputNode.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else {
                errorMessage = "No microphone is available."
                AmbientMusic.shared.micActive = false
                return
            }
            audioEngine = engine
            tapFormat = format

            wantsListening = true
            isListening = true
            statusText = "Listening…"

            startSegment()
            engine.prepare()
            try engine.start()

            Task {
                try? await Task.sleep(for: .seconds(5))
                if isListening && peakLevel < 0.02 {
                    errorMessage = SpeechSupport.silentMicHint
                }
            }
        } catch {
            errorMessage = error.localizedDescription
            finishListening(completed: false)
        }
    }

    private func startSegment() {
        guard wantsListening, let recognizer else { return }

        segmentID += 1
        let id = segmentID
        segmentCount = 0
        segmentStartedAt = Date()

        task?.cancel()
        request?.endAudio()

        let newRequest = SFSpeechAudioBufferRecognitionRequest()
        newRequest.shouldReportPartialResults = true
        newRequest.taskHint = .dictation
        newRequest.contextualStrings = [phrase]
        request = newRequest

        guard let engine = audioEngine, let format = tapFormat else { return }
        let input = engine.inputNode
        input.removeTap(onBus: 0)
        Self.installTap(on: input, format: format, request: newRequest) { [weak self] value in
            Task { @MainActor [weak self] in
                self?.receive(level: value)
            }
        }

        task = Self.makeTask(recognizer: recognizer, request: newRequest) { [weak self] text, isFinal, errorText in
            Task { @MainActor [weak self] in
                self?.handle(text: text, isFinal: isFinal, failed: errorText != nil, errorText: errorText, segment: id)
            }
        }
    }

    // These two run on audio / speech threads, so they must not be main-actor isolated.
    nonisolated private static func installTap(
        on input: AVAudioInputNode,
        format: AVAudioFormat,
        request: SFSpeechAudioBufferRecognitionRequest,
        onLevel: @escaping @Sendable (Float) -> Void
    ) {
        nonisolated(unsafe) let req = request
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            req.append(buffer)
            onLevel(SpeechSupport.level(of: buffer))
        }
    }

    nonisolated private static func makeTask(
        recognizer: SFSpeechRecognizer,
        request: SFSpeechAudioBufferRecognitionRequest,
        handler: @escaping @Sendable (String?, Bool, String?) -> Void
    ) -> SFSpeechRecognitionTask {
        recognizer.recognitionTask(with: request) { result, error in
            let errorText: String? = error.map { SpeechSupport.explain($0) }
            handler(result?.bestTranscription.formattedString, result?.isFinal ?? false, errorText)
        }
    }

    private func receive(level value: Float) {
        guard isListening else { return }
        peakLevel = max(peakLevel, value)
        let now = Date()
        guard now.timeIntervalSince(lastLevelUpdate) > 0.05 else { return }
        lastLevelUpdate = now
        level = value
        if value > 0.06 && errorMessage == SpeechSupport.silentMicHint {
            errorMessage = nil
        }
    }

    // MARK: Results

    private func handle(text: String?, isFinal: Bool, failed: Bool, errorText: String?, segment: Int) {
        guard segment == segmentID, wantsListening else { return }
        if let errorText { lastError = errorText }

        let hasText = !(text ?? "").isEmpty

        if let text, hasText {
            heardText = String(text.suffix(80))
            let found = countIn?(text) ?? Self.occurrences(of: targetSkeleton, in: text)
            if found > segmentCount { segmentCount = found }
            let total = min(bankedCount + segmentCount, target)
            if total != count { count = total }
            if count >= target {
                finishListening(completed: true)
                return
            }
        }

        if isFinal || failed {
            if !hasText {
                let quick = Date().timeIntervalSince(segmentStartedAt) < 1.5
                failureStreak = (failed && quick) ? failureStreak + 1 : 0
            } else {
                failureStreak = 0
            }

            bankedCount += segmentCount
            segmentCount = 0

            if failureStreak >= 4 {
                errorMessage = lastError ?? "Couldn't hear you clearly. Check your internet connection and try again."
                finishListening(completed: false)
                return
            }

            Task {
                try? await Task.sleep(for: .milliseconds(300))
                if wantsListening && segment == segmentID { startSegment() }
            }
        }
    }

    /// Stops gently: stop feeding sound to speech recognition, stop the microphone, and only half a
    /// second later let go of the old engine and the audio session (letting go at once can crash).
    private func finishListening(completed done: Bool) {
        wantsListening = false
        segmentID += 1
        let stopping: Int = segmentID

        if let engine = audioEngine {          // only touch the microphone if listening really started
            engine.inputNode.removeTap(onBus: 0)
            if engine.isRunning { engine.stop() }
            retiredEngine = engine
        }
        audioEngine = nil
        tapFormat = nil
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil

        isListening = false
        level = 0
        statusText = done ? "🙏" : ""
        if done { completed = true }

        Task {
            try? await Task.sleep(for: .milliseconds(500))
            guard segmentID == stopping, !wantsListening else { return }
            retiredEngine = nil
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            AmbientMusic.shared.micActive = false     // the music comes back softly
        }
    }

    // MARK: Fuzzy matching

    /// Reduces text to a rough "sound skeleton" so spelling differences
    /// ("namah" / "nama", "shivaya" / "shivay", "ohm" / "om") still match.
    nonisolated static func skeleton(_ text: String) -> String {
        var t = text.lowercased()
        t = t.replacingOccurrences(of: "ohm", with: "om")
        t = t.replacingOccurrences(of: "aum", with: "om")
        var out = ""
        for ch in t where ch.isASCII && ch.isLetter {
            if "aeiouh".contains(ch) { continue }
            let c: Character = (ch == "w") ? "v" : ch
            if out.last == c { continue }
            out.append(c)
        }
        return out
    }

    nonisolated static func occurrences(of needle: String, in text: String) -> Int {
        guard !needle.isEmpty else { return 0 }
        let hay = skeleton(text)
        var found = 0
        var range = hay.startIndex..<hay.endIndex
        while let match = hay.range(of: needle, range: range) {
            found += 1
            range = match.upperBound..<hay.endIndex
        }
        return found
    }
}
