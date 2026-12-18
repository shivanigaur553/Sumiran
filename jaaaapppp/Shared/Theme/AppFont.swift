//
//  AppFont.swift
//  Sumiran
//  Owner: shared: the whole team (agree changes together)
//
//  Sumiran's typeface: Gotu by Ek Type (SIL Open Font License; see Licenses/Gotu-OFL.txt).
//  Gotu covers English and Devanagari, so mantras and text share one look. Use it with .font(.gotu(size)).
//

import SwiftUI
import UIKit
import CoreText

enum AppFont {
    /// The font's PostScript name.
    static let name = "Gotu-Regular"

    /// Makes the bundled Gotu font available, and uses it in navigation bars, tab bar and segmented pickers.
    static func register() {
        // the font file lives in Resources/; Xcode usually copies it to the top of the app bundle
        if let url = Bundle.main.url(forResource: "Gotu-Regular", withExtension: "ttf")
            ?? Bundle.main.url(forResource: "Gotu-Regular", withExtension: "ttf", subdirectory: "Resources") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)    // an error only means it is already registered
        }
        if let title = UIFont(name: name, size: 17), let large = UIFont(name: name, size: 32),
           let small = UIFont(name: name, size: 11), let control = UIFont(name: name, size: 14) {
            let bar = UINavigationBar.appearance()
            bar.titleTextAttributes = [.font: title]
            bar.largeTitleTextAttributes = [.font: large]
            UIBarButtonItem.appearance().setTitleTextAttributes([.font: title], for: .normal)
            UITabBarItem.appearance().setTitleTextAttributes([.font: small], for: .normal)
            UISegmentedControl.appearance().setTitleTextAttributes([.font: control], for: .normal)
        }
    }

    /// Gotu as a UIKit font (used to measure words in the Pustika); the system font if Gotu is missing.
    static func uiFont(size: CGFloat) -> UIFont {
        UIFont(name: name, size: size) ?? UIFont.systemFont(ofSize: size, weight: .semibold)
    }
}

extension Font {
    /// Gotu at a size. It grows and shrinks with the person's text size setting, like the system fonts.
    static func gotu(_ size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(AppFont.name, size: size, relativeTo: style)
    }
}
