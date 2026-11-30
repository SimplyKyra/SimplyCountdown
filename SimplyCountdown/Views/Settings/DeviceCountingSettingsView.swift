//
//  DeviceCountingSettingsView.swift
//  SimplyCountdown
//
//  What "Auto" means on this device. Applies straight away (it's a preference, not a
//  record), stays on this device, and refreshes this device's widgets.
//

import SwiftUI

struct DeviceCountingSettingsView: View {
    @State private var defaults = DeviceCountDefaultsStore.load()

    var body: some View {
        Form {
            Section {
                Picker("Timed countdowns", selection: $defaults.timed) {
                    ForEach(CountStyle.options(hasTime: true).filter { $0 != .auto }) { style in
                        Text(style.displayName).tag(style)
                    }
                }
                Picker("Just-the-day countdowns", selection: $defaults.dayOnly) {
                    ForEach(CountStyle.options(hasTime: false).filter { $0 != .auto }) { style in
                        Text(style.displayName).tag(style)
                    }
                }
            } footer: {
                Text("Used when a countdown or widget is set to Auto. Each device keeps its own choice, so a phone can count sleeps while an iPad counts hours.")
            }

            Section {
                Button("Use this device's usual way") {
                    defaults = DeviceCountDefaultsStore.platformDefault
                }
            }
        }
        .navigationTitle("How to count here")
        .onChange(of: defaults) { _, newValue in
            DeviceCountDefaultsStore.save(newValue)
            CountdownChanges.didChange()
        }
    }
}

#Preview {
    NavigationStack {
        DeviceCountingSettingsView()
    }
}
