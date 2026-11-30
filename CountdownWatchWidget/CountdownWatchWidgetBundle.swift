//
//  CountdownWatchWidgetBundle.swift
//  CountdownWatchWidget
//
//  Placeholder so the extension builds and embeds. Replaced by the Smart Stack
//  rectangular widget and the watch-face families in step 7.
//

import WidgetKit
import SwiftUI

@main
struct CountdownWatchWidgetBundle: WidgetBundle {
    var body: some Widget {
        PlaceholderWatchWidget()
    }
}

struct WatchPlaceholderEntry: TimelineEntry {
    let date: Date
}

struct WatchPlaceholderProvider: TimelineProvider {
    func placeholder(in context: Context) -> WatchPlaceholderEntry { WatchPlaceholderEntry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (WatchPlaceholderEntry) -> Void) {
        completion(WatchPlaceholderEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WatchPlaceholderEntry>) -> Void) {
        completion(Timeline(entries: [WatchPlaceholderEntry(date: .now)], policy: .never))
    }
}

struct PlaceholderWatchWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PlaceholderWatchCountdown", provider: WatchPlaceholderProvider()) { _ in
            Text(SharedConstants.appNameShort)
                .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName(SharedConstants.appNameShort)
        .supportedFamilies([.accessoryRectangular])
    }
}
