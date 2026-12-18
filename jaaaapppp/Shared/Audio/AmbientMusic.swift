//
//  AmbientMusic.swift
//  Sumiran
//  Owner: shared: the whole team (agree changes together)
//
//  Soft background music for the whole app, switched by the Music setting.
//

import Foundation
import AVFoundation

/// Soft background music for the whole app: a slow tanpura drone (sumiran_ambient.wav), looping quietly.
/// One setting, `app.musicEnabled`, turns it on or off. It rests while the microphone listens (Auto Jaap,
/// Pustika) and while the app is in the background, and fades in and out instead of cutting.
/// It plays in the "ambient" audio mode, so it mixes with other apps and follows the silent switch.
@MainActor
final class AmbientMusic {
    static let shared = AmbientMusic()
    static let storageKey = "app.musicEnabled"
    private static let volume: Float = 0.28

    static var isOn: Bool {
        UserDefaults.standard.object(forKey: storageKey) as? Bool ?? true
    }

    /// True while Auto Jaap or the Pustika is listening.
    var micActive = false { didSet { if micActive != oldValue { refresh() } } }
    /// True while the app is on screen.
    var inForeground = true { didSet { if inForeground != oldValue { refresh() } } }

    private var player: AVAudioPlayer?
    private var pauseTask: Task<Void, Never>?

    private init() {}

    /// Plays or rests, by the setting and what the app is doing now.
    func refresh() {
        if Self.isOn && inForeground && !micActive { fadeIn() } else { fadeOut() }
    }

    private func fadeIn() {
        pauseTask?.cancel()
        pauseTask = nil
        if player == nil {
            guard let url = Bundle.main.url(forResource: "sumiran_ambient", withExtension: "wav")
                    ?? Bundle.main.url(forResource: "sumiran_ambient", withExtension: "wav", subdirectory: "Resources"),
                  let made = try? AVAudioPlayer(contentsOf: url) else { return }
            made.numberOfLoops = -1
            made.volume = 0
            made.prepareToPlay()
            player = made
        }
        guard let player else { return }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
        if !player.isPlaying { player.play() }
        player.setVolume(Self.volume, fadeDuration: 1.6)
    }

    private func fadeOut() {
        guard let player, player.isPlaying, pauseTask == nil else { return }
        player.setVolume(0, fadeDuration: 0.6)
        pauseTask = Task {
            try? await Task.sleep(for: .milliseconds(650))
            guard !Task.isCancelled else { return }
            player.pause()
            pauseTask = nil
        }
    }
}
