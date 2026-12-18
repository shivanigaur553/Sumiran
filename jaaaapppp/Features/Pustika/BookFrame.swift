//
//  BookFrame.swift
//  Sumiran
//  Owner: Drashya · Pustika
//
//  The book-page frame around a Pustika picture.
//

import SwiftUI

// MARK: - The book

/// The picture book drawn as a real book: leather cover, page edges, a spine shadow, tilted back a little.
struct BookFrame<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(alignment: .leading) {
                LinearGradient(colors: [Color.black.opacity(0.22), Color.clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: 22)
                    .allowsHitTesting(false)
            }
            .background {
                ZStack {
                    // the stack of pages under the top page
                    ForEach(1...3, id: \.self) { k in
                        RoundedRectangle(cornerRadius: 6)
                            .fill(k % 2 == 0 ? Color(hex: 0xF3E8D2) : Color(hex: 0xFBF3E2))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(hex: 0xD9C8A8), lineWidth: 0.5))
                            .offset(x: CGFloat(k) * 2.5, y: CGFloat(k) * 2)
                    }
                }
            }
            .padding(.leading, 12)
            .padding([.top, .bottom], 10)
            .padding(.trailing, 18)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(LinearGradient(colors: [Color(hex: 0x7A3A22), Color(hex: 0x4E2214)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(RoundedRectangle(cornerRadius: 11).stroke(Color(hex: 0xC8964A).opacity(0.7), lineWidth: 1.2).padding(4))
            )
            .rotation3DEffect(.degrees(7), axis: (x: 1, y: 0, z: 0), anchor: .bottom, perspective: 0.5)
            .shadow(color: Color.black.opacity(0.3), radius: 16, x: 4, y: 12)
    }
}
