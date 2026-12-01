//
//  WatchSnapshotStore.swift
//  SimplyCountdown
//
//  The watch's copy of the countdowns. The iPhone sends a `WatchSnapshotPayload`
//  over WatchConnectivity; the watch app writes it here, in the watch's own App
//  Group container, and the watch widget reads it. The watch only reads in v1.
//

import Foundation

nonisolated struct WatchSnapshotPayload: Codable, Hashable, Sendable {
    /// Bump if the shape changes in a way an older watch app can't read.
    static let currentVersion = 1
    /// Key used in the WatchConnectivity dictionaries.
    static let messageKey = "countdownSnapshot"

    var version: Int = currentVersion
    /// When the phone built it. Newer always wins.
    var generated: Date
    var countdowns: [CountdownSnapshot]

    /// What the phone sends: everything still coming up, plus anything finished in the
    /// last few days (so "Done · nice work" can show), soonest first and capped so
    /// the message stays small.
    static func make(
        from all: [CountdownSnapshot],
        now: Date,
        calendar: Calendar,
        keepDoneForDays: Int = 3,
        limit: Int = 30
    ) -> WatchSnapshotPayload {
        let cutoff = calendar.date(byAdding: .day, value: -keepDoneForDays, to: calendar.startOfDay(for: now)) ?? now
        let kept = all
            .filter { !CountdownCounter.isDone($0.timing, now: now, calendar: calendar) || $0.timing.targetDate >= cutoff }
            .sorted { $0.timing.targetDate < $1.timing.targetDate }
        return WatchSnapshotPayload(generated: now, countdowns: Array(kept.prefix(limit)))
    }

    func encoded() throws -> Data {
        try JSONEncoder().encode(self)
    }

    static func decode(_ data: Data) throws -> WatchSnapshotPayload {
        try JSONDecoder().decode(WatchSnapshotPayload.self, from: data)
    }
}

nonisolated enum WatchSnapshotStore {
    private static let filename = "WatchSnapshot.json"

    private static var fileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: SharedConstants.appGroupID)?
            .appending(path: filename)
    }

    /// False when the App Group container can't be opened (usually provisioning).
    static var isAvailable: Bool {
        fileURL != nil
    }

    static func load() -> WatchSnapshotPayload? {
        guard let fileURL, let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? WatchSnapshotPayload.decode(data)
    }

    /// Saves the payload unless what's stored is newer (messages can arrive out of
    /// order). Returns true if it was saved.
    @discardableResult
    static func save(_ payload: WatchSnapshotPayload) -> Bool {
        guard let fileURL else { return false }
        if let existing = load(), existing.generated > payload.generated {
            return false
        }
        do {
            try payload.encoded().write(to: fileURL, options: .atomic)
            return true
        } catch {
            return false
        }
    }
}
