//
//  MalaHaptics.swift
//  Sumiran
//  Owner: Harshita · Tap Jaap
//
//  Bead-like vibrations with Core Haptics (works on a real iPhone, not in the Simulator).
//

import UIKit
import CoreHaptics

@MainActor
final class MalaHaptics {
    static let shared = MalaHaptics()

    private var engine: CHHapticEngine?
    private var engineRunning = false
    private let supported: Bool = CHHapticEngine.capabilitiesForHardware().supportsHaptics

    // used if Core Haptics is unavailable or fails
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let notify = UINotificationFeedbackGenerator()

    private init() {}

    private var strength: HapticStrength {
        let saved = UserDefaults.standard.string(forKey: HapticStrength.storageKey) ?? ""
        return HapticStrength(rawValue: saved) ?? .strong
    }

    // MARK: Engine

    /// Call when the counting screen appears, so the first tap has no delay.
    func prepare() {
        rigid.prepare()
        heavy.prepare()
        guard supported, engine == nil else { return }
        do {
            let newEngine = try CHHapticEngine()
            newEngine.playsHapticsOnly = true
            newEngine.isAutoShutdownEnabled = true
            newEngine.resetHandler = { @Sendable [weak self] in
                Task { @MainActor in self?.engineRunning = false }
            }
            newEngine.stoppedHandler = { @Sendable [weak self] _ in
                Task { @MainActor in self?.engineRunning = false }
            }
            engine = newEngine
        } catch {
            engine = nil
        }
    }

    private func startIfNeeded() -> CHHapticEngine? {
        if engine == nil { prepare() }
        guard let engine else { return nil }
        if !engineRunning {
            do {
                try engine.start()
                engineRunning = true
            } catch {
                return nil
            }
        }
        return engine
    }

    private func play(_ events: [CHHapticEvent], curves: [CHHapticParameterCurve] = [], fallback: () -> Void) {
        guard supported, let engine = startIfNeeded() else {
            fallback()
            return
        }
        do {
            let pattern = try CHHapticPattern(events: events, parameterCurves: curves)
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            engineRunning = false
            fallback()
        }
    }

    private func knock(at time: TimeInterval, intensity: Float, sharpness: Float) -> CHHapticEvent {
        CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: min(1, intensity)),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
            ],
            relativeTime: time
        )
    }

    private func hum(at time: TimeInterval, duration: TimeInterval, intensity: Float, sharpness: Float) -> CHHapticEvent {
        CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: min(1, intensity)),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
            ],
            relativeTime: time,
            duration: duration
        )
    }

    // MARK: Patterns

    /// One bead: a crisp click and, a moment later, a soft wooden thud.
    func bead() {
        AppSound.bead()
        let s = strength.scale
        guard s > 0 else { return }
        play([
            knock(at: 0, intensity: 1.0 * s, sharpness: 0.75),
            knock(at: 0.028, intensity: 0.55 * s, sharpness: 0.15)
        ]) {
            rigid.impactOccurred(intensity: CGFloat(s))
        }
    }

    /// A marker bead: two firm knocks with a short body.
    func milestone() {
        AppSound.milestone()
        let s = strength.scale
        guard s > 0 else { return }
        play([
            knock(at: 0, intensity: 1.0 * s, sharpness: 0.5),
            hum(at: 0.01, duration: 0.08, intensity: 0.6 * s, sharpness: 0.2),
            knock(at: 0.12, intensity: 1.0 * s, sharpness: 0.5)
        ]) {
            heavy.impactOccurred(intensity: CGFloat(s))
            Task {
                try? await Task.sleep(for: .milliseconds(120))
                self.heavy.impactOccurred(intensity: CGFloat(s))
            }
        }
    }

    /// The goal: a strong knock, then a rumble that fades out over a second.
    func complete() {
        AppSound.complete()
        let s = strength.scale
        guard s > 0 else { return }
        let fade = CHHapticParameterCurve(
            parameterID: .hapticIntensityControl,
            controlPoints: [
                CHHapticParameterCurve.ControlPoint(relativeTime: 0, value: 1.0),
                CHHapticParameterCurve.ControlPoint(relativeTime: 0.4, value: 0.7),
                CHHapticParameterCurve.ControlPoint(relativeTime: 1.1, value: 0.0)
            ],
            relativeTime: 0.15
        )
        play([
            knock(at: 0, intensity: 1.0 * s, sharpness: 0.6),
            knock(at: 0.1, intensity: 0.9 * s, sharpness: 0.4),
            hum(at: 0.15, duration: 1.1, intensity: 0.85 * s, sharpness: 0.25)
        ], curves: [fade]) {
            notify.notificationOccurred(.success)
        }
    }

}
