//
//  MalaKind.swift
//  Sumiran
//  Owner: Harshita · Tap Jaap
//
//  The six malas (Rudraksha, Tulsi, Chandan …): their beads, colours, meaning and when they unlock.
//

import Foundation

// MARK: - The malas

enum MalaKind: String, CaseIterable, Identifiable {
    case rudraksha, tulsi, chandan, raktaChandan, kamalGatta, sphatik

    var id: String { rawValue }
    static let storageKey = "mala.kind"
    /// Developer mode switch: every mala is available without waiting for days of jaap.
    static let unlockAllKey = "dev.unlockAllMalas"
    /// The first mala, chosen during onboarding: it is yours from day one.
    static let starterKey = "mala.starter"

    static var starter: MalaKind {
        MalaKind(rawValue: UserDefaults.standard.string(forKey: starterKey) ?? "") ?? .rudraksha
    }

    /// Days of jaap at each step: your first mala, then the others in order.
    private static let steps: [Int] = [0, 7, 21, 40, 72, 108]

    var name: String {
        switch self {
        case .rudraksha: "Rudraksha"
        case .tulsi: "Tulsi"
        case .chandan: "Chandan"
        case .raktaChandan: "Rakta Chandan"
        case .kamalGatta: "Kamal Gatta"
        case .sphatik: "Sphatik"
        }
    }

    var hindi: String {
        switch self {
        case .rudraksha: "रुद्राक्ष"
        case .tulsi: "तुलसी"
        case .chandan: "चंदन"
        case .raktaChandan: "रक्त चंदन"
        case .kamalGatta: "कमल गट्टा"
        case .sphatik: "स्फटिक"
        }
    }

    /// What the mala is traditionally believed to bring.
    var meaning: String {
        switch self {
        case .rudraksha: "Strength and protection from negativity"
        case .tulsi: "Devotion and peace of mind"
        case .chandan: "Coolness and deep concentration"
        case .raktaChandan: "Courage and energy"
        case .kamalGatta: "Prosperity and inner strength"
        case .sphatik: "Purity and positive energy"
        }
    }

    /// Days of jaap needed to unlock this mala. Your first mala needs none; the others follow
    /// in order (Rudraksha, Tulsi, Chandan, Rakta Chandan, Kamal Gatta, Sphatik) at 7, 21, 40, 72 and 108.
    var unlockDays: Int {
        let first: MalaKind = MalaKind.starter
        if self == first { return 0 }
        let others: [MalaKind] = MalaKind.allCases.filter { $0 != first }
        let position: Int = (others.firstIndex(of: self) ?? 0) + 1
        return MalaKind.steps[min(position, MalaKind.steps.count - 1)]
    }

    func isUnlocked(days: Int) -> Bool {
        UserDefaults.standard.bool(forKey: MalaKind.unlockAllKey) || days >= unlockDays
    }

    /// The saved choice if it is unlocked, otherwise your first mala.
    static func usable(_ raw: String, days: Int) -> MalaKind {
        guard let kind = MalaKind(rawValue: raw), kind.isUnlocked(days: days) else { return starter }
        return kind
    }
}
