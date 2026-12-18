//
//  WritingLayout.swift
//  Sumiran
//  Owner: Drashya · Pustika
//
//  Where each written name goes on the page (layout), cached per god and goal.
//

import SwiftUI
import UIKit

// MARK: - Layout: which word goes where

struct PlacedWord {
    let wordIndex: Int
    let x: CGFloat       // left edge, unit space
    let y: CGFloat       // vertical centre, unit space
    let width: CGFloat
    let accent: Bool     // written in saffron (halo, crown, bow, ...)
    var colorIndex: Int? = nil   // a colour from the artist's colour map, if there is one
}

struct WritingLayout {
    let words: [String]
    var placed: [PlacedWord]
    let fontUnit: CGFloat
    /// Colours from the artist's colour map (0xRRGGBB), used by words with a colorIndex.
    var palette: [UInt32] = []
    /// The artist's line drawing (an asset name), drawn on top of the words.
    var lineArt: String? = nil
    /// A god's picture from the Pustika book (Assets: pustika_<id>), revealed in colour as you chant.
    var pictureAsset: String? = nil
    /// On a picture page: how many names fill the picture (one for each chant of the goal).
    var pictureNames: Int = 108

    /// Ruled lines of a notebook page (unit space); ruleGap 0 means a plain page.
    var ruleStart: CGFloat = 0
    var ruleGap: CGFloat = 0
    /// Written at the top of the page, like "॥ श्री ॥" in a Ram Naam book.
    var header: String? = nil

    /// A notebook page, as in a Ram Naam Lekhan book: the mantra written along ruled lines, left to right,
    /// line after line, exactly `mantras` times. The writing is as big as fits. Every 27th mantra is in saffron.
    static func notebook(words rawWords: [String], mantras: Int) -> WritingLayout {
        let words: [String] = rawWords.isEmpty ? ["राम"] : rawWords
        let perMantra: Int = words.count
        let needed: Int = max(1, mantras) * perMantra
        let left: CGFloat = 0.13, right: CGFloat = 0.95, top: CGFloat = 0.13, bottom: CGFloat = 0.97

        func flow(_ fontUnit: CGFloat) -> (placed: [PlacedWord], gap: CGFloat)? {
            let widths = measuredWidths(for: words, fontUnit: fontUnit)
            let space: CGFloat = fontUnit * 0.32
            let gap: CGFloat = fontUnit * 1.8
            var placed: [PlacedWord] = []
            var row = 0
            var x: CGFloat = left
            let mantraWidth: CGFloat = widths.reduce(0, +) + space * CGFloat(perMantra - 1)
            for i in 0..<needed {
                let wordIndex: Int = i % perMantra
                let width: CGFloat = widths[wordIndex]
                // keep a whole mantra on one line when it fits on a line at all
                let startsMantra: Bool = wordIndex == 0
                let wraps: Bool = startsMantra && mantraWidth <= right - left
                    ? x + mantraWidth > right
                    : x + width > right
                if wraps && x > left {
                    row += 1
                    x = left
                }
                let lineY: CGFloat = top + gap * CGFloat(row + 1)
                if lineY > bottom { return nil }
                let mantraIndex: Int = i / perMantra
                placed.append(PlacedWord(wordIndex: wordIndex, x: x, y: lineY - fontUnit * 0.5, width: width,
                                         accent: (mantraIndex + 1) % 27 == 0))
                x += width + space
                if wordIndex == perMantra - 1 { x += space * 1.4 }    // a little more room between mantras
            }
            return (placed, gap)
        }

        var low: CGFloat = 0.012
        var high: CGFloat = 0.075
        var best: (placed: [PlacedWord], gap: CGFloat) = flow(low) ?? ([], 0.03)
        for _ in 0..<16 {
            let middle: CGFloat = (low + high) / 2
            if let attempt = flow(middle) {
                best = attempt
                low = middle
            } else {
                high = middle
            }
        }
        var layout = WritingLayout(words: words, placed: best.placed, fontUnit: low)
        layout.ruleStart = top + best.gap
        layout.ruleGap = best.gap
        layout.header = "॥ श्री ॥"
        return layout
    }

    /// Adds the artist's colours and line drawing for this god, when they exist.
    func dressed(for art: MantraArt) -> WritingLayout {
        var copy = self
        if let map = ColorRegionMap.named("colors_" + art.id) {
            copy.palette = map.palette.map { $0 & 0xFFFFFF }
            copy.placed = placed.map { word in
                var w = word
                w.colorIndex = map.paletteIndex(atX: word.x + word.width / 2, y: word.y)
                return w
            }
        }
        if UIImage(named: "line_" + art.id) != nil { copy.lineArt = "line_" + art.id }
        return copy
    }

    /// Real width of each word in Gotu (the font the words are written in), as a fraction of the page width.
    private static func measuredWidths(for words: [String], fontUnit: CGFloat) -> [CGFloat] {
        let font: UIFont = AppFont.uiFont(size: 100)
        return words.map { word in
            let natural: CGFloat = (word as NSString).size(withAttributes: [.font: font]).width / 100
            return max(0.030, natural * fontUnit + 0.002)
        }
    }

    /// `scale` makes the words bigger (fewer fit) or smaller (more fit).
    static func build(words rawWords: [String], mask: MaskGrid, accent: MaskGrid, scale: CGFloat = 1) -> WritingLayout {
        let words: [String] = rawWords.isEmpty ? ["ॐ"] : rawWords
        let fontUnit: CGFloat = 0.0219 * scale
        let lineStep: CGFloat = 0.0238 * scale
        let gap: CGFloat = 0.0075 * scale
        let slide: CGFloat = 0.006 * scale
        let widths: [CGFloat] = measuredWidths(for: words, fontUnit: fontUnit)
        var placed: [PlacedWord] = []
        var next = 0
        var y: CGFloat = 0.012

        while y < 0.985 - 0.024 {
            var x: CGFloat = 0.012
            let centreY: CGFloat = y + 0.0115
            while x < 0.988 {
                let index: Int = next % words.count
                let width: CGFloat = widths[index]
                let centreX: CGFloat = x + width * 0.5
                if x + width <= 0.988 && mask.inside(centreX, centreY) {
                    let isAccent: Bool = accent.inside(centreX, centreY)
                    placed.append(PlacedWord(wordIndex: index, x: x, y: centreY, width: width, accent: isAccent))
                    next += 1
                    x += width + gap
                } else {
                    x += slide
                }
            }
            y += lineStep
        }
        return WritingLayout(words: words, placed: placed, fontUnit: fontUnit)
    }
}

@MainActor
enum WritingCache {
    static var layouts: [String: WritingLayout] = [:]

    static func layout(for art: MantraArt) -> WritingLayout {
        goalLayout(for: art, mantras: 108)
    }

    /// A page that holds exactly `mantras` repetitions of the mantra (27, 54 or 108).
    /// A god with a picture (colors_<id> in Assets) is written inside the picture, each word in its area's colour;
    /// a typed mantra is written line by line on a notebook page.
    static func goalLayout(for art: MantraArt, mantras: Int) -> WritingLayout {
        let key = "page:\(mantras):" + art.id + ":" + art.words.joined(separator: "|")
        if let cached = layouts[key] { return cached }
        let built: WritingLayout
        if art.id != "custom", let picture = PustikaPicture.forArt(art.id) {
            var page = WritingLayout(words: art.words, placed: [], fontUnit: 0.03)
            page.pictureAsset = picture.asset
            page.pictureNames = max(1, mantras)
            built = page
        } else if let map = ColorRegionMap.named("colors_" + art.id) {
            built = pictureLayout(words: art.words, mask: map.mask, mantras: mantras).dressed(for: art)
        } else {
            built = WritingLayout.notebook(words: art.words, mantras: mantras)
        }
        layouts[key] = built
        return built
    }

    /// The words are made just big enough that the picture is full after that many chants.
    private static func pictureLayout(words: [String], mask: MaskGrid, mantras: Int) -> WritingLayout {
        let perMantra: Int = max(1, words.count)
        let needed: Int = max(1, mantras) * perMantra
        var low: CGFloat = 0.5
        var high: CGFloat = 4.0
        var best = WritingLayout.build(words: words, mask: mask, accent: MaskGrid.empty, scale: low)
        if best.placed.count >= needed {
            for _ in 0..<14 {
                let middle: CGFloat = (low + high) / 2
                let attempt = WritingLayout.build(words: words, mask: mask, accent: MaskGrid.empty, scale: middle)
                if attempt.placed.count >= needed {
                    best = attempt
                    low = middle
                } else {
                    high = middle
                }
            }
        }
        return WritingLayout(words: best.words, placed: Array(best.placed.prefix(needed)), fontUnit: best.fontUnit)
    }

    /// The layout a saved page was written with.
    static func layout(forPage page: PustikaPage) -> WritingLayout {
        let art = MantraArt.forPage(page)
        if let goal = page.goal { return goalLayout(for: art, mantras: goal) }
        return layout(for: art)
    }
}
