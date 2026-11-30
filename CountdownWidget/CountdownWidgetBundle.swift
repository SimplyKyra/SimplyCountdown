//
//  CountdownWidgetBundle.swift
//  CountdownWidget
//
//  Placeholder widget so the extension builds and embeds. Replaced by the
//  configurable countdown widgets in step 6.
//

import WidgetKit
import SwiftUI

@main
struct CountdownWidgetBundle: WidgetBundle {
    var body: some Widget {
        PlaceholderCountdownWidget()
    }
}

struct PlaceholderEntry: TimelineEntry {
    let date: Date
}

struct PlaceholderProvider: TimelineProvider {
    func placeholder(in context: Context) -> PlaceholderEntry { PlaceholderEntry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (PlaceholderEntry) -> Void) {
        completion(PlaceholderEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PlaceholderEntry>) -> Void) {
        completion(Timeline(entries: [PlaceholderEntry(date: .now)], policy: .never))
    }
}

struct PlaceholderCountdownWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PlaceholderCountdown", provider: PlaceholderProvider()) { _ in
            Text(SharedConstants.appNameShort)
                .foregroundStyle(Color.skMulberry)
                .containerBackground(Color.skIvory, for: .widget)
        }
        .configurationDisplayName(SharedConstants.appNameShort)
        .supportedFamilies([.systemSmall])
    }
}
