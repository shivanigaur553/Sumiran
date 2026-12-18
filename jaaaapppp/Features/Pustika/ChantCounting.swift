//
//  ChantCounting.swift
//  Sumiran
//  Owner: Drashya · Pustika
//
//  Counts how many times a god's name appears in heard speech (Pustika).
//

import Foundation

// MARK: - Likhit jaap: one chant writes one mantra

/// Counts how many times a god's mantra was said in a piece of speech.
/// Each kind of word is counted separately ("gam" and "ganapataye" in one chant still make one chant),
/// and spelling variants of the same word ("shivay", "shivaya") count together.
enum ChantCounting {
    static func count(in transcript: String, for art: MantraArt) -> Int {
        if art.keywords.isEmpty {
            // a mantra you typed yourself: look for its sound in what was heard
            let phrase: String = art.words.joined(separator: " ")
            return MantraSpeechCounter.occurrences(of: MantraSpeechCounter.skeleton(phrase), in: transcript)
        }
        let tokens: [String] = transcript
            .lowercased()
            .components(separatedBy: .whitespacesAndNewlines)
            .map { $0.trimmingCharacters(in: .punctuationCharacters) }
            .filter { !$0.isEmpty }
        let longKeywordSounds: [String] = art.keywords
            .filter { $0.count >= 5 }
            .map { MantraSpeechCounter.skeleton($0) }

        var perWord: [String: Int] = [:]
        for token in tokens {
            let sound: String = MantraSpeechCounter.skeleton(token)
            let key: String = sound.isEmpty ? token : sound
            if art.keywords.contains(token) {
                perWord[key, default: 0] += 1
            } else if token.count >= 5, sound.count >= 3, longKeywordSounds.contains(sound) {
                perWord[key, default: 0] += 1
            }
        }
        return perWord.values.max() ?? 0
    }
}
