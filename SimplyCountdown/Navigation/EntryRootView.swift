//
//  EntryRootView.swift
//  SimplyCountdown
//
//  Simply Remember It picks tabs (iPhone) or a sidebar (iPad) here, once per launch.
//  With only two sections, tabs everywhere is enough: the Countdowns tab is a split
//  view, so iPad still gets list-beside-detail. Add an EntrySidebar here if Mac or a
//  third section arrives.
//

import SwiftUI

struct EntryRootView: View {
    var body: some View {
        EntryTab()
    }
}

#Preview {
    EntryRootView()
        .environment(NavigationCoordinator())
}
