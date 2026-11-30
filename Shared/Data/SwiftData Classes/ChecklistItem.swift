//
//  ChecklistItem.swift
//  SimplyCountdown
//
//  Getting-ready list item: text and a checkbox, nothing else. If a feature would
//  need a date or a reminder, it belongs in Simply Remember It, not here.
//

import Foundation
import SwiftData

@Model
final class ChecklistItem {
    var text: String = ""
    var isDone: Bool = false
    var sortOrder: Int = 0

    var created: Date = Date.now
    var lastUpdated: Date = Date.now

    /// Lets the large widget's checkbox intent find this item.
    var widgetUUID: UUID?
    @Transient var widgetIDPerm: UUID {
        if let widgetUUID { return widgetUUID }
        let newID = UUID()
        widgetUUID = newID
        return newID
    }

    var countdown: Countdown?

    init(text: String = "", isDone: Bool = false, sortOrder: Int = 0) {
        self.text = text
        self.isDone = isDone
        self.sortOrder = sortOrder
        self.widgetUUID = UUID()
    }
}
