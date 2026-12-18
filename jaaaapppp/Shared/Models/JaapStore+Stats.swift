//
//  JaapStore+Stats.swift
//  Sumiran
//  Owner: shared: the whole team (agree changes together)
//
//  Numbers worked out from the saved sessions: today's count, totals, streak, days practised.
//  Created by Shivani Gaur on 14/11/26.
//

import Foundation

extension JaapStore {
    /// How many different days you have done jaap. One bead grows on the tree for each.
    var daysPracticed: Int {
        Set(history.map { Calendar.current.startOfDay(for: $0.date) }).count
    }
}

extension JaapStore {
    var todayCount: Int {
        history
            .filter { Calendar.current.isDateInToday($0.date) }
            .reduce(0) { $0 + $1.count }
    }

    var totalCount: Int {
        history.reduce(0) { $0 + $1.count }
    }

    /// Sessions that reached their goal (Tap Jaap, Auto Jaap or a Pustika page). Each one grows a bead on
    /// the Home tree; a session left unfinished does not.
    var completedSessions: Int {
        history.filter { $0.target > 0 && $0.count >= $0.target }.count
    }

    /// Consecutive days with at least one saved session.
    /// If you haven't chanted yet today, yesterday's streak still counts.
    var streak: Int {
        let cal = Calendar.current
        let days = Set(history.map { cal.startOfDay(for: $0.date) })
        var day = cal.startOfDay(for: Date())

        if !days.contains(day) {
            guard let yesterday = cal.date(byAdding: .day, value: -1, to: day),
                  days.contains(yesterday) else { return 0 }
            day = yesterday
        }

        var result = 0
        while days.contains(day) {
            result += 1
            guard let previous = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return result
    }
}
