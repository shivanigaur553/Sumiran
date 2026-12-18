//
//  Mantra.swift
//  Sumiran
//  Owner: shared: the whole team (agree changes together)
//
//  The mantras you can chant (MantraOption) and the Mantra of the Day (DailyMantra).
//  Created by Shivani Gaur on 14/11/26.
//

import Foundation

struct MantraOption: Identifiable, Hashable {
    let name: String
    let deity: String
    let devanagari: String
    var id: String { name }

    static let shiva = MantraOption(name: "Om Namah Shivaya", deity: "Lord Shiva", devanagari: "ॐ नमः शिवाय")
    static let ganesha = MantraOption(name: "Om Gam Ganapataye Namah", deity: "Lord Ganesha", devanagari: "ॐ गं गणपतये नमः")
    static let vishnu = MantraOption(name: "Om Namo Bhagavate Vasudevaya", deity: "Lord Vishnu", devanagari: "ॐ नमो भगवते वासुदेवाय")
    static let lakshmi = MantraOption(name: "Om Shreem Mahalakshmyai Namah", deity: "Goddess Lakshmi", devanagari: "ॐ श्रीं महालक्ष्म्यै नमः")
    static let saraswati = MantraOption(name: "Om Aim Saraswatyai Namah", deity: "Goddess Saraswati", devanagari: "ॐ ऐं सरस्वत्यै नमः")
    static let hanuman = MantraOption(name: "Om Ham Hanumate Namah", deity: "Lord Hanuman", devanagari: "ॐ हं हनुमते नमः")
    static let surya = MantraOption(name: "Om Suryaya Namah", deity: "Lord Surya", devanagari: "ॐ सूर्याय नमः")
    static let shani = MantraOption(name: "Om Sham Shanaishcharaya Namah", deity: "Lord Shani", devanagari: "ॐ शं शनैश्चराय नमः")

    static let all: [MantraOption] = [shiva, ganesha, vishnu, lakshmi, saraswati, hanuman, surya, shani]
}

// MARK: - Mantra of the day
// Each day of the week is traditionally dedicated to a god.

struct DailyMantra {
    let weekday: String         // e.g. "Monday · Somvar"
    let mantra: MantraOption
    let note: String

    static func forDate(_ date: Date = Date()) -> DailyMantra {
        switch Calendar.current.component(.weekday, from: date) {     // 1 is Sunday
        case 1: DailyMantra(weekday: "Sunday · Ravivar", mantra: .surya,
                            note: "Surya, the giver of light and health")
        case 2: DailyMantra(weekday: "Monday · Somvar", mantra: .shiva,
                            note: "Shiva, for peace and inner strength")
        case 3: DailyMantra(weekday: "Tuesday · Mangalvar", mantra: .hanuman,
                            note: "Hanuman, for courage and protection")
        case 4: DailyMantra(weekday: "Wednesday · Budhvar", mantra: .ganesha,
                            note: "Ganesha, remover of obstacles")
        case 5: DailyMantra(weekday: "Thursday · Guruvar", mantra: .vishnu,
                            note: "Vishnu, for wisdom and guidance")
        case 6: DailyMantra(weekday: "Friday · Shukravar", mantra: .lakshmi,
                            note: "Lakshmi, for abundance and grace")
        default: DailyMantra(weekday: "Saturday · Shanivar", mantra: .shani,
                             note: "Shani, for patience and discipline")
        }
    }
}
