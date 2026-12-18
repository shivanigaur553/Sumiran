//
//  JaapFeature.swift
//  Sumiran
//  Owner: shared: the whole team (agree changes together)
//
//  Small app-wide choices: the practice modes (JaapFeature) and the tabs (AppTab).
//

import Foundation

enum JaapFeature: Int, CaseIterable, Identifiable {
    case tap, auto, likhit

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .tap: "Tap Jaap"
        case .auto: "Auto Jaap"
        case .likhit: "Pustika"
        }
    }

    var subtitle: String {
        switch self {
        case .tap: "A real mala, bead by bead"
        case .auto: "Spoken mantras, counted by voice"
        case .likhit: "Each chant writes the name once"
        }
    }

    var icon: String {
        switch self {
        case .tap: "hand.tap"
        case .auto: "waveform"
        case .likhit: "book.closed"
        }
    }
}

enum AppTab: Hashable {
    case home, jaap
}
