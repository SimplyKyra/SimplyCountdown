//
//  CountdownNote.swift
//  SimplyCountdown
//
//  A short line (about 40 characters) that rotates daily on widgets.
//

import Foundation
import SwiftData

@Model
final class CountdownNote {
    static let suggestedMaxLength = 40

    var text: String = ""
    var sortOrder: Int = 0

    var created: Date = Date.now
    var lastUpdated: Date = Date.now

    var countdown: Countdown?

    init(text: String = "", sortOrder: Int = 0) {
        self.text = text
        self.sortOrder = sortOrder
    }
}
