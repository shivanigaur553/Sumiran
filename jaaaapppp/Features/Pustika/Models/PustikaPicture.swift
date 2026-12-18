//
//  PustikaPicture.swift
//  Sumiran
//  Owner: Drashya · Pustika
//
//  Which gods have a Pustika picture, and the image asset for each.
//

import UIKit

struct PustikaPicture {
    let id: String          // the god (MantraArt id) whose mantra writes this picture
    let asset: String
    let title: String

    /// The order of the book's pages.
    static let all: [PustikaPicture] = [
        PustikaPicture(id: "krishna", asset: "pustika_krishna", title: "Krishna"),
        PustikaPicture(id: "ram", asset: "pustika_ram", title: "Ram and Sita"),
        PustikaPicture(id: "hanuman", asset: "pustika_hanuman", title: "Ram and Hanuman"),
        PustikaPicture(id: "shiva", asset: "pustika_shiva", title: "Shiva in the Himalayas"),
        PustikaPicture(id: "vishnu", asset: "pustika_vishnu", title: "Vishnu on the lotus"),
        PustikaPicture(id: "ganesha", asset: "pustika_ganesha", title: "Ganesha")
    ]

    static func forArt(_ id: String) -> PustikaPicture? {
        all.first { $0.id == id && UIImage(named: $0.asset) != nil }
    }

    /// The gods with a picture, in book order.
    static var pictured: [MantraArt] {
        all.compactMap { picture in
            UIImage(named: picture.asset) == nil ? nil : MantraArt.all.first(where: { $0.id == picture.id })
        }
    }

    /// Every god in the book: those with a picture first, then the goddesses whose name is written
    /// line by line on a parchment page.
    static var arts: [MantraArt] {
        let withPicture = pictured
        let rest = MantraArt.all.filter { art in !withPicture.contains(where: { $0.id == art.id }) }
        return withPicture + rest
    }
}
