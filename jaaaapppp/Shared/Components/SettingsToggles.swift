//
//  SettingsToggles.swift
//  Sumiran
//  Owner: shared: the whole team (agree changes together)
//
//  The Sound and Music switches, used on Profile and in the Jaap tab.
//

import SwiftUI

// MARK: - Sound and music

/// The switch for the app's background music (`AmbientMusic`): shown on Profile and in the Feel card.
struct MusicToggleRow: View {
    /// True when the row sits inside a card of its own, so it draws no background.
    var plain = false
    @AppStorage(AmbientMusic.storageKey) private var musicOn = true

    var body: some View {
        Toggle(isOn: $musicOn) {
            Label("Music", systemImage: musicOn ? "music.note" : "music.note.slash")
                .font(.gotu(16))
                .foregroundStyle(JaapTheme.brown)
                .contentTransition(.symbolEffect(.replace))
        }
        .tint(JaapTheme.gold)
        .padding(.horizontal, plain ? 0 : 16)
        .padding(.vertical, plain ? 0 : 12)
        .background(plain ? Color.clear : JaapTheme.card, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(plain ? Color.clear : JaapTheme.border, lineWidth: 1))
        .onChange(of: musicOn) { _, _ in AmbientMusic.shared.refresh() }
        .sensoryFeedback(.selection, trigger: musicOn)
    }
}

/// The one switch for every sound in the app (`AppSound`): shown on Profile and next to Vibration.
struct SoundToggleRow: View {
    /// True when the row sits inside a card of its own, so it draws no background.
    var plain = false
    @AppStorage(AppSound.storageKey) private var soundOn = true

    var body: some View {
        Toggle(isOn: $soundOn) {
            Label("Sound", systemImage: soundOn ? "speaker.wave.2" : "speaker.slash")
                .font(.gotu(16))
                .foregroundStyle(JaapTheme.brown)
                .contentTransition(.symbolEffect(.replace))
        }
        .tint(JaapTheme.gold)
        .padding(.horizontal, plain ? 0 : 16)
        .padding(.vertical, plain ? 0 : 12)
        .background(plain ? Color.clear : JaapTheme.card, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(plain ? Color.clear : JaapTheme.border, lineWidth: 1))
        .onChange(of: soundOn) { _, on in if on { AppSound.bead() } }      // hear it as it turns on
        .sensoryFeedback(.selection, trigger: soundOn)
    }
}
