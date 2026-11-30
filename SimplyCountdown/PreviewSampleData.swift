//
//  PreviewSampleData.swift
//  SimplyCountdown
//

import Foundation
import SwiftData

enum PreviewSampleData {
    static let container: ModelContainer = {
        do {
            let container = try SharedModelContainer.inMemory()
            insertSamples(into: container.mainContext)
            return container
        } catch {
            fatalError("Preview container failed: \(error)")
        }
    }()

    static func insertSamples(into context: ModelContext) {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: .now)

        let ortho = Countdown(
            title: "Ortho",
            targetDate: calendar.date(byAdding: DateComponents(day: 6, hour: 9, minute: 30), to: start) ?? .now,
            hasTime: true,
            dayOfNote: "Pancakes after"
        )
        context.insert(ortho)
        for (index, text) in ["You've got this", "Grandma's pancakes", "Soft foods list is ready"].enumerated() {
            let note = CountdownNote(text: text, sortOrder: index)
            context.insert(note)
            note.countdown = ortho
        }
        for (index, text) in ["Pick a comfy outfit", "Pack a book", "Charge headphones"].enumerated() {
            let item = ChecklistItem(text: text, sortOrder: index)
            context.insert(item)
            item.countdown = ortho
        }

        let vacation = Countdown(
            title: "Beach trip",
            targetDate: calendar.date(byAdding: .day, value: 41, to: start) ?? .now
        )
        context.insert(vacation)
    }
}
