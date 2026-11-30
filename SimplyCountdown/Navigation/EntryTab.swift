//
//  EntryTab.swift
//  SimplyCountdown
//

import SwiftUI
import UserSettings

struct EntryTab: View {
    @Environment(NavigationCoordinator.self) private var nav

    var body: some View {
        @Bindable var nav = nav
        // `.tabItem` rather than the `Tab` API: `Tab` needs iOS 18 and the floor is 17.
        TabView(selection: $nav.selectedTab) {
            CountdownsSplitTab()
                .tabItem {
                    Label(
                        StringConstants.entryTabControlsCountdown[0].displayName,
                        systemImage: StringConstants.entryTabControlsCountdown[0].systemImageName
                    )
                }
                .tag(0)

            NavigationStack(path: $nav.pathSettings) {
                SettingsView()
                    .navigationDestination(for: StringConstants.entrySecondaryDestination.self) { dest in
                        GetViewForInnerDestination(destination: dest)
                    }
            }
            .tabItem {
                Label(
                    StringConstants.entryTabControlsCountdown[1].displayName,
                    systemImage: StringConstants.entryTabControlsCountdown[1].systemImageName
                )
            }
            .tag(1)
        }
    }
}

/// The countdown list, with the chosen countdown beside it when there's room (iPad,
/// large iPhones in landscape) and pushed when there isn't. One view type in every
/// posture, following Simply Remember It's `TaskSplitTab`.
private struct CountdownsSplitTab: View {
    @Environment(NavigationCoordinator.self) private var nav

    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    // Collapsed opens on the list, never the empty placeholder.
    @State private var compactColumn: NavigationSplitViewColumn = .sidebar

    var body: some View {
        @Bindable var nav = nav
        NavigationSplitView(columnVisibility: $columnVisibility, preferredCompactColumn: $compactColumn) {
            CountdownListView()
                .navigationDestination(item: $nav.countdownsSelection) { dest in
                    GetViewForInnerDestination(destination: dest)
                        .id(dest)
                }
                .navigationSplitViewColumnWidth(min: 320, ideal: 380, max: 520)
        } detail: {
            ContentUnavailableView(
                "Pick a countdown",
                systemImage: "hourglass",
                description: Text("Choose one from the list to see it here.")
            )
        }
        .navigationSplitViewStyle(.balanced)
    }
}

#Preview {
    EntryTab()
        .environment(NavigationCoordinator())
}
