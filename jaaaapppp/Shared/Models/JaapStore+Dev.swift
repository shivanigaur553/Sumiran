//
//  JaapStore+Dev.swift
//  Sumiran
//  Owner: shared: the whole team (agree changes together)
//
//  Developer mode helper: erase all saved data.
//

import Foundation

extension JaapStore {
    /// Removes every saved jaap and Pustika page.
    func eraseEverything() {
        history = []
        pages = []
        UserDefaults.standard.removeObject(forKey: "mantraJaap.history")
        UserDefaults.standard.removeObject(forKey: "mantraJaap.pages")
    }
}
