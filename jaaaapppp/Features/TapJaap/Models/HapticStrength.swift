//
//  HapticStrength.swift
//  Sumiran
//  Owner: Harshita · Tap Jaap
//
//  How strong the mala vibration is (saved setting).
//

import Foundation

enum HapticStrength: String, CaseIterable, Identifiable {
    case off, soft, medium, strong

    var id: String { rawValue }

    /// What people see: what each bead will feel like.
    var label: String {
        switch self {
        case .off: "No vibration"
        case .soft: "Light touch"
        case .medium: "Like a bead"
        case .strong: "Firm click"
        }
    }

    var scale: Float {
        switch self {
        case .off: 0
        case .soft: 0.45
        case .medium: 0.75
        case .strong: 1.0
        }
    }

    static let storageKey = "haptics.strength"
}
