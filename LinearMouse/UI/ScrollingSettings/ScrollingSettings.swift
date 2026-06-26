// MIT License
// Copyright (c) 2021-2026 LinearMouse

import SwiftUI

struct ScrollingSettings: View {
    var body: some View {
        DetailView {
            VStack(alignment: .leading) {
                Header()

                Form {
                    EnhancedWheelSupportSection()

                    ReverseScrollingSection()

                    ScrollingModeSection()

                    ModifierKeysSection()
                }
                .modifier(FormViewModifier())
            }
        }
    }
}
