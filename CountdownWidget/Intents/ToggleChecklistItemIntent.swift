//
//  ToggleChecklistItemIntent.swift
//  CountdownWidget
//
//  The large widget's checkbox. The configuration intent, entity and count-style
//  option now live in WidgetShared/ so the watch widget uses them too.
//

import AppIntents

struct ToggleChecklistItemIntent: AppIntent {
    static var title: LocalizedStringResource { "Check Off Getting-Ready Item" }
    static var isDiscoverable: Bool { false }

    @Parameter(title: "Item ID")
    var itemID: String

    init() {}

    init(itemID: UUID) {
        self.itemID = itemID.uuidString
    }

    func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: itemID) {
            try await WidgetFetchActor.shared.toggleChecklistItem(id: id)
        }
        return .result()
    }
}
