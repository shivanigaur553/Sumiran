//
//  SpeechSupport.swift
//  Sumiran
//  Owner: Nikita · Auto Jaap
//
//  Microphone and speech-recognition permissions, and turning heard speech into comparable text.
//

import Foundation
import Speech
import AVFoundation

/// Shared helpers for Auto Jaap and the Pustika pencil.
enum SpeechSupport {
    /// iOS closes the app on the spot if it asks for the microphone or speech recognition without these
    /// two texts in its Info settings. Checking first turns that crash into a clear message.
    static var missingPermissionText: String? {
        let info = Bundle.main.infoDictionary ?? [:]
        var missing: [String] = []
        if info["NSMicrophoneUsageDescription"] == nil {
            missing.append("Privacy - Microphone Usage Description")
        }
        if info["NSSpeechRecognitionUsageDescription"] == nil {
            missing.append("Privacy - Speech Recognition Usage Description")
        }
        guard !missing.isEmpty else { return nil }
        return "This build can't use the microphone yet. In Xcode, select the app target, open the Info tab and add: "
            + missing.joined(separator: " and ") + "."
    }

    static let silentMicHint = "I can't hear any sound. Check the microphone isn't muted and that Microphone is allowed for this app in Settings. On the Simulator, choose an input under I/O ▸ Audio Input."

    /// The first recogniser that is ready: English (India), then English (US), then the device language.
    static func makeRecognizer() -> SFSpeechRecognizer? {
        let candidates: [SFSpeechRecognizer?] = [
            SFSpeechRecognizer(locale: Locale(identifier: "en-IN")),
            SFSpeechRecognizer(locale: Locale(identifier: "en-US")),
            SFSpeechRecognizer()
        ]
        for candidate in candidates {
            if let candidate, candidate.isAvailable { return candidate }
        }
        return candidates.compactMap { $0 }.first
    }

    /// Loudness of one audio buffer, 0...1 (square-rooted so quiet speech still moves the meter).
    // MARK: Permissions
    // iOS answers these pop-ups on a background thread. The answers are taken in plain non-isolated
    // functions so that Swift never treats them as main-thread code (which would stop the app).

    nonisolated static func askSpeechPermission(_ done: @escaping @Sendable (Bool) -> Void) {
        if SFSpeechRecognizer.authorizationStatus() == .authorized {
            done(true)
            return
        }
        SFSpeechRecognizer.requestAuthorization { status in
            done(status == .authorized)
        }
    }

    nonisolated static func askMicPermission(_ done: @escaping @Sendable (Bool) -> Void) {
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            done(true)
        case .denied:
            done(false)
        default:
            AVAudioApplication.requestRecordPermission { granted in
                done(granted)
            }
        }
    }

    /// Asks for speech recognition, then the microphone. Returns a message if either is refused.
    nonisolated static func requestPermissions() async -> String? {
        let speechOK: Bool = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            askSpeechPermission { ok in continuation.resume(returning: ok) }
        }
        guard speechOK else {
            return "Speech Recognition is not allowed for Sumiran. Turn it on in Settings › Privacy & Security › Speech Recognition, then try again."
        }
        let micOK: Bool = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            askMicPermission { ok in continuation.resume(returning: ok) }
        }
        guard micOK else {
            return "Microphone access is not allowed for Sumiran. Turn it on in Settings › Privacy & Security › Microphone, then try again."
        }
        return nil
    }

    nonisolated static func level(of buffer: AVAudioPCMBuffer) -> Float {
        guard let channels = buffer.floatChannelData else { return 0 }
        let samples = channels[0]
        let count = Int(buffer.frameLength)
        guard count > 0 else { return 0 }
        var sum: Float = 0
        for i in 0..<count {
            let value: Float = samples[i]
            sum += value * value
        }
        let rms: Float = (sum / Float(count)).squareRoot()
        return min(1, rms.squareRoot() * 2.2)
    }

    /// Turns a speech error into something a person can act on, keeping the code for reporting.
    nonisolated static func explain(_ error: Error) -> String {
        let ns = error as NSError
        let code = ns.code
        if ns.domain == "kAFAssistantErrorDomain" {
            switch code {
            case 1101, 1107:
                return "Speech recognition didn't start (code \(code)). This often means Dictation or Siri is off: turn on Settings ▸ General ▸ Keyboard ▸ Enable Dictation."
            case 1110:
                return "No speech was detected. Try again a little louder."
            case 203, 209:
                return "The speech service didn't answer (code \(code)). Check your internet connection."
            default:
                break
            }
        }
        return "\(ns.localizedDescription) (code \(code))"
    }
}
