//
//  CountdownFonts.swift
//  SimplyCountdown
//
//  Playfair Display for big numbers and titles, Nunito for everything else, Caveat
//  for countdown names. The font files aren't bundled yet: `Font.custom` quietly
//  falls back to the system font when a face is missing, so the app looks plain but
//  works. To turn them on, add the .ttf files to each target and list them under
//  UIAppFonts ("Fonts provided by application"). Nothing else changes.
//
//  All faces scale with Dynamic Type via `relativeTo`.
//

import SwiftUI

nonisolated extension Font {
    /// Big countdown number.
    static func skNumber(_ style: Font.TextStyle = .largeTitle) -> Font {
        .custom("PlayfairDisplay-Bold", size: baseSize(for: style) * 1.6, relativeTo: style)
    }

    /// Screen and section titles.
    static func skTitle(_ style: Font.TextStyle = .title2) -> Font {
        .custom("PlayfairDisplay-SemiBold", size: baseSize(for: style), relativeTo: style)
    }

    /// Countdown names: her handwriting stand-in.
    static func skHandwritten(_ style: Font.TextStyle = .title3) -> Font {
        .custom("Caveat-SemiBold", size: baseSize(for: style) * 1.25, relativeTo: style)
    }

    /// Everything else.
    static func skBody(_ style: Font.TextStyle = .body) -> Font {
        .custom("Nunito-Regular", size: baseSize(for: style), relativeTo: style)
    }

    /// The small uppercase unit under the number ("SLEEPS").
    static func skUnit(_ style: Font.TextStyle = .caption) -> Font {
        .custom("Nunito-Bold", size: baseSize(for: style), relativeTo: style)
    }

    /// Default point sizes at the standard Dynamic Type setting, so `relativeTo`
    /// scales from the same place the system styles do.
    private static func baseSize(for style: Font.TextStyle) -> CGFloat {
        switch style {
        case .largeTitle: 34
        case .title: 28
        case .title2: 22
        case .title3: 20
        case .headline, .body: 17
        case .callout: 16
        case .subheadline: 15
        case .footnote: 13
        case .caption: 12
        case .caption2: 11
        default: 17
        }
    }
}
