//
//  JaapStyle.swift
//  Sumiran
//  Owner: Harshita · Tap Jaap
//
//  The three Tap Jaap styles: the hanging mala, the lotus pond and the diya mandala.
//

import Foundation

enum JaapStyle: String, CaseIterable, Identifiable {
    case normal = "Normal Jaap Counter"
    case lotus = "Lotus Blooming"
    case mandala = "Mandala Creation"

    var id: String { rawValue }

    var shortName: String {
        switch self {
        case .normal: return "Classic Mala"
        case .lotus: return "Lotus Bloom"
        case .mandala: return "Mandala"
        }
    }

}
