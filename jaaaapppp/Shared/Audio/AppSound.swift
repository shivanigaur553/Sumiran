//
//  AppSound.swift
//  Sumiran
//  Owner: shared: the whole team (agree changes together)
//
//  Short sound effects (bead tock, milestone, goal chime), switched by the Sound setting.
//

import Foundation
import AudioToolbox

enum AppSound {
    static let storageKey = "app.soundEnabled"

    static var isOn: Bool {
        UserDefaults.standard.object(forKey: storageKey) as? Bool ?? true
    }

    static func bead() { play(1104) }          // tock
    static func milestone() { play(1103) }     // tink
    static func complete() { play(1111) }      // a short chime

    private static func play(_ id: SystemSoundID) {
        guard isOn else { return }
        AudioServicesPlaySystemSound(id)
    }
}
