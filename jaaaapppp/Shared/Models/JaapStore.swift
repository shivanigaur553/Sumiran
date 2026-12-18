//
//  JaapStore.swift
//  Sumiran
//  Owner: shared: the whole team (agree changes together)
//
//  JaapStore keeps every saved session and Pustika page, and saves them in UserDefaults.
//

import Foundation
import Combine

// MARK: - Store

@MainActor
final class JaapStore: ObservableObject {
    @Published var history: [JaapSession] = []
    @Published var pages: [PustikaPage] = []

    private let historyKey = "mantraJaap.history"
    private let pagesKey = "mantraJaap.pages"

    init() {
        if let data = UserDefaults.standard.data(forKey: historyKey),
           let saved = try? JSONDecoder().decode([JaapSession].self, from: data) {
            history = saved
        }
        if let data = UserDefaults.standard.data(forKey: pagesKey),
           let saved = try? JSONDecoder().decode([PustikaPage].self, from: data) {
            pages = saved
        }
    }

    func save(_ session: JaapSession) {
        history.insert(session, at: 0)
        if let data = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(data, forKey: historyKey)
        }
    }

    func addPage(_ page: PustikaPage) {
        pages.insert(page, at: 0)
        if let data = try? JSONEncoder().encode(pages) {
            UserDefaults.standard.set(data, forKey: pagesKey)
        }
    }
}
