//
//  Theme.swift
//  Sumiran
//  Owner: shared: the whole team (agree changes together)
//
//  The Burgundy & Cream colours (JaapTheme) and Color(hex:).
//

import SwiftUI

enum JaapTheme {
    // Rose Puja: sandal-cream paper, deep kumkum maroon and soft rose, like a puja room in morning light
    static let background = Color(hex: 0xF8F0E8)   // sandal cream
    static let card       = Color(hex: 0xFFF9F2)   // warm white
    static let brown      = Color(hex: 0x48202D)   // deep plum (main text)
    static let secondary  = Color(hex: 0xA56E73)   // muted rose (secondary text)
    static let gold       = Color(hex: 0x70283D)   // kumkum maroon (primary: buttons, highlights)
    static let accent     = Color(hex: 0xC77D87)   // soft rose (accent)
    static let border     = Color(hex: 0xE2C8C2)   // rose hairline
    static let onAccent   = Color(hex: 0xFFF9F2)   // text on maroon buttons
    static let danger     = Color(hex: 0xB3261E)   // errors and reset
}

extension JaapTheme {
    static let backdrop = LinearGradient(
        colors: [Color(hex: 0xF8EEE4), Color(hex: 0xF4E6DA), Color(hex: 0xEEDACB)],
        startPoint: .top,
        endPoint: .bottom
    )
}

extension Color {
    init(hex: UInt) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
