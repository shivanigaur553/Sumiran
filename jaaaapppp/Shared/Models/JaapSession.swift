//
//  JaapSession.swift
//  Sumiran
//  Owner: shared: the whole team (agree changes together)
//
//  Data saved after practice: one JaapSession per sitting, one PustikaPage per finished Pustika picture.
//

import Foundation

struct JaapSession: Identifiable, Codable {
    var id = UUID()
    var mantra: String
    var count: Int
    var target: Int
    var mode: String
    var date: Date
    var duration: Int
}

struct PustikaPage: Identifiable, Codable {
    var id = UUID()
    var deity: String
    var mantra: String
    var date: Date
    /// How many chants the picture was sized for (nil for older pages, which use the dense layout).
    var goal: Int? = nil
}
