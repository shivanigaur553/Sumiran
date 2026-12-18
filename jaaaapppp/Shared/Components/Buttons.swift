//
//  Buttons.swift
//  Sumiran
//  Owner: shared: the whole team (agree changes together)
//
//  Shared buttons: the main burgundy button (GoldButton) and the round ✕ (CloseCircleButton).
//

import SwiftUI

/// A round ✕ button.
struct CloseCircleButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(JaapTheme.brown)
                .frame(width: 30, height: 30)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .accessibilityLabel("Close")
    }
}

struct GoldButton: View {
    let title: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.gotu(16))
                .foregroundStyle(JaapTheme.onAccent)
                .frame(maxWidth: .infinity)
                .frame(height: 30)
        }
        .buttonStyle(.glassProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .tint(JaapTheme.gold)
    }
}
