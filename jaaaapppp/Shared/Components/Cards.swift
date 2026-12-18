//
//  Cards.swift
//  Sumiran
//  Owner: shared: the whole team (agree changes together)
//
//  SoftCard: the cream card used for sections.
//

import SwiftUI

struct SoftCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(17)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(JaapTheme.card, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(JaapTheme.border, lineWidth: 1))
    }
}
