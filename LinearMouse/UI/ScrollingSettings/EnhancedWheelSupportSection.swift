// MIT License
// Copyright (c) 2021-2026 LinearMouse

import SwiftUI

extension ScrollingSettings {
    struct EnhancedWheelSupportSection: View {
        @ObservedObject private var state = ScrollingSettingsState.shared

        var body: some View {
            if state.enhancedWheelSupportGloballyEnabled {
                Section {
                    HStack {
                        Text("Enhanced wheel support")
                        Spacer()
                        Text(state.enhancedWheelSupportCapable ? (state.enhancedWheelSupportEnabled ? "Enabled" : "Off") : "Not supported")
                            .foregroundColor(state.enhancedWheelSupportEnabled ? .green : .secondary)
                    }
                    if state.enhancedWheelSupportCapable {
                        HStack {
                            Text("Vertical multiplier")
                            Spacer()
                            Text(state.verticalResolutionMultiplier)
                                .foregroundColor(.secondary)
                        }
                        HStack {
                            Text("Horizontal multiplier")
                            Spacer()
                            Text(state.horizontalResolutionMultiplier)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .modifier(SectionViewModifier())
            }
        }
    }
}
