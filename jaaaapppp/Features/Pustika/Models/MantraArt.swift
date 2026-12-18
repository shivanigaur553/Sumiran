//
//  MantraArt.swift
//  Sumiran
//  Owner: Drashya · Pustika
//
//  A god's picture for the Pustika and the name written into it (MantraArt), and the one chosen now (ChantedArt).
//

import Foundation
import Combine

enum DeityFigure: String {
    case ganesha, shiva, ram, hanuman, krishna, vishnu, lakshmi, saraswati, generic
}

struct MantraArt: Identifiable, Hashable {
    let id: String
    let deity: String
    let title: String
    /// The words the pencil writes over and over, in order.
    let words: [String]
    /// Spellings the speech recogniser is likely to produce.
    let keywords: [String]
    let figure: DeityFigure

    static let all: [MantraArt] = [
        MantraArt(id: "ram", deity: "Lord Rama", title: "Ram",
                  words: ["राम"],
                  keywords: ["ram", "raam", "rama", "raama", "rahm", "राम", "रामा"],
                  figure: .ram),
        MantraArt(id: "shiva", deity: "Lord Shiva", title: "Shiva",
                  words: ["शिव"],
                  keywords: ["shiva", "shiv", "siva", "sheev", "shivji", "शिव", "शिवा"],
                  figure: .shiva),
        MantraArt(id: "ganesha", deity: "Lord Ganesha", title: "Ganesha",
                  words: ["गणेश"],
                  keywords: ["ganesh", "ganesha", "ganesa", "gonesh", "गणेश", "गणेशा"],
                  figure: .ganesha),
        MantraArt(id: "vishnu", deity: "Lord Vishnu", title: "Vishnu",
                  words: ["विष्णु"],
                  keywords: ["vishnu", "vishnoo", "bishnu", "visnu", "विष्णु", "विष्णू"],
                  figure: .vishnu),
        MantraArt(id: "lakshmi", deity: "Goddess Lakshmi", title: "Lakshmi",
                  words: ["लक्ष्मी"],
                  keywords: ["lakshmi", "laxmi", "lakshmee", "lakshmy", "लक्ष्मी", "लक्ष्मि"],
                  figure: .lakshmi),
        MantraArt(id: "saraswati", deity: "Goddess Saraswati", title: "Saraswati",
                  words: ["सरस्वती"],
                  keywords: ["saraswati", "sarasvati", "saraswathi", "saraswaty", "सरस्वती", "सरस्वति"],
                  figure: .saraswati),
        MantraArt(id: "hanuman", deity: "Lord Hanuman", title: "Hanuman",
                  words: ["हनुमान"],
                  keywords: ["hanuman", "hanumana", "hanumaan", "hanumon", "हनुमान", "हनुमाना"],
                  figure: .hanuman),
        MantraArt(id: "krishna", deity: "Lord Krishna", title: "Krishna",
                  words: ["कृष्ण"],
                  keywords: ["krishna", "krishn", "krsna", "krishan", "kishan", "कृष्ण", "कृष्णा"],
                  figure: .krishna),
        MantraArt(id: "durga", deity: "Goddess Durga", title: "Durga",
                  words: ["दुर्गा"],
                  keywords: ["durga", "durgaa", "durge", "dorga", "दुर्गा", "दुर्गे"],
                  figure: .generic)
    ]

    /// A mantra the person typed themselves. It is drawn inside a meditating figure.
    static func custom(_ text: String) -> MantraArt? {
        let words = text.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        guard !words.isEmpty else { return nil }
        return MantraArt(id: "custom", deity: "Your mantra", title: "Custom",
                         words: words, keywords: [], figure: .generic)
    }

    /// Finds the art for a saved Pustika page (older pages used the same deity names).
    static func forPage(_ page: PustikaPage) -> MantraArt {
        if let known = all.first(where: { $0.deity == page.deity }) { return known }
        let words = page.mantra.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        return MantraArt(id: "custom", deity: page.deity, title: "Custom",
                         words: words.isEmpty ? ["ॐ"] : words, keywords: [], figure: .generic)
    }

    /// Picks the mantra that best matches what was heard, or nil if nothing matches.
    static func match(_ transcript: String) -> MantraArt? {
        let tokens: [String] = transcript
            .lowercased()
            .components(separatedBy: .whitespacesAndNewlines)
            .map { $0.trimmingCharacters(in: .punctuationCharacters) }
            .filter { !$0.isEmpty }

        var best: MantraArt?
        var bestScore = 0

        for art in all {
            var score = 0
            for token in tokens {
                if art.keywords.contains(token) {
                    score += 2
                } else if token.count >= 5 && art.fuzzyMatches(token) {
                    score += 1
                }
            }
            if score > bestScore {
                bestScore = score
                best = art
            }
        }
        return best
    }

    /// Same idea as Auto Jaap: compare rough "sound skeletons" so small spelling
    /// differences still match. Only used for longer words, to avoid false matches.
    private func fuzzyMatches(_ token: String) -> Bool {
        let heard = MantraSpeechCounter.skeleton(token)
        guard heard.count >= 3 else { return false }
        for keyword in keywords where keyword.count >= 5 {
            if MantraSpeechCounter.skeleton(keyword) == heard { return true }
        }
        return false
    }
}

/// The god being written. Set by a chip, or by the first chant the microphone hears.
@MainActor
extension MantraArt {
    /// The sacred picture you write for each god.
    var pictureName: String {
        if id != "custom", let picture = PustikaPicture.forArt(id) { return picture.title }
        return "Name page"
    }
}

final class ChantedArt: ObservableObject {
    @Published var art: MantraArt?
}
