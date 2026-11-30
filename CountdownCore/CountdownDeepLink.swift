//
//  CountdownDeepLink.swift
//  SimplyCountdown
//
//  simplycountdown://countdown/<uuid>. Shared so the widget that builds the URL and
//  the app that reads it can't drift apart. Like Simply Move It and Simply Remember
//  It, the scheme isn't registered: a widget's widgetURL goes straight to its own app.
//

import Foundation

nonisolated enum CountdownDeepLink {
    static func url(for id: UUID) -> URL {
        URL(string: "\(SharedConstants.widgetURLScheme)://countdown/\(id.uuidString)")!
    }

    static func countdownID(from url: URL) -> UUID? {
        guard url.scheme == SharedConstants.widgetURLScheme, url.host() == "countdown" else { return nil }
        return UUID(uuidString: url.lastPathComponent)
    }
}
