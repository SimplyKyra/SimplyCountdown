//
//  SharedModelContainer.swift
//  SimplyCountdown
//
//  Same shape as Simply Remember It's, without its pre-App-Group migration (this app
//  never had a store anywhere else).
//

import Foundation
import SwiftData

nonisolated enum SharedModelContainer {
    enum ContainerError: LocalizedError {
        case appGroupUnavailable(String)

        var errorDescription: String? {
            switch self {
            case .appGroupUnavailable(let identifier):
                "App Group container unavailable: \(identifier)"
            }
        }
    }

    static let schema = Schema([
        Countdown.self,
        CountdownNote.self,
        ChecklistItem.self,
    ])

    /// App Group store URL, shared between the app and the iOS widget.
    static var storeURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: SharedConstants.appGroupID)?
            .appending(path: SharedConstants.appGroupFilename)
    }

    /// True inside the widget extension.
    static var isExtensionProcess: Bool {
        Bundle.main.bundleURL.pathExtension == "appex"
    }

    /// The real disk-backed store. The app owns one through `BaseModelContainerStore`
    /// so a failure shows a retry screen instead of crashing or running on empty data.
    ///
    /// The widget opens the same file with CloudKit off. It only reads (and ticks
    /// checkboxes); the app process does all syncing. Letting an extension sync too
    /// caused crashes in Simply Remember It (see its SharedModelContainer).
    static func makeContainer() throws -> ModelContainer {
        guard let storeURL else {
            throw ContainerError.appGroupUnavailable(SharedConstants.appGroupID)
        }
        let configuration = ModelConfiguration(
            schema: schema,
            url: storeURL,
            allowsSave: true,
            cloudKitDatabase: isExtensionProcess ? .none : .private(SharedConstants.cloudKitContainerID)
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    /// For the widget extension: never crash the process, fall back to empty memory.
    static let widgetContainer: ModelContainer = {
        do {
            return try makeContainer()
        } catch {
#if DEBUG
            print("⚠️ Widget couldn't open the store: \(error)")
#endif
        }
        if let fallback = try? ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]
        ) {
            return fallback
        }
        fatalError("Simply Countdown couldn't create its data store.")
    }()

    /// In-memory container for previews and tests.
    static func inMemory() throws -> ModelContainer {
        try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)]
        )
    }
}
