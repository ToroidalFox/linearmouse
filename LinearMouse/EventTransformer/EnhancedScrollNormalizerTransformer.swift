// MIT License
// Copyright (c) 2021-2026 LinearMouse

import Foundation
import os.log

class EnhancedScrollNormalizerTransformer: EventTransformer {
    private static let log = OSLog(subsystem: Bundle.main.bundleIdentifier!, category: "EnhancedWheel")

    func transform(_ event: CGEvent) -> CGEvent? {
        guard event.type == .scrollWheel else {
            return event
        }

        if event.isLinearMouseSyntheticEvent {
            return event
        }

        guard let device = DeviceManager.shared.deviceFromCGEvent(event),
              device.pointerDevice.enhancedWheelSupportEnabled
        else {
            return event
        }

        let view = ScrollWheelEventView(event)
        os_log(
            "before: %{public}@",
            log: Self.log,
            type: .info,
            String(describing: view.matrixValue),
        )
        let eventSource = CGEventSource(event: event)
        let verticalResolution = Double(device.pointerDevice.verticalMaximumResolution)
        let horizontalResolution = Double(device.pointerDevice.horizontalMaximumResolution)
        let wasContinuous = view.continuous
        view.continuous = true

        guard eventSource != nil else {
            return event
        }

        let pixelsPerLine = eventSource!.pixelsPerLine

        if verticalResolution != 1 {
            view.deltaYPt /= verticalResolution
            view.deltaYFixedPt = view.deltaYFixedPt * (wasContinuous ? 1 : pixelsPerLine) / verticalResolution
        }
        if horizontalResolution != 1 {
            view.deltaXPt /= horizontalResolution
            view.deltaXFixedPt = view.deltaXFixedPt * (wasContinuous ? 1 : pixelsPerLine) / horizontalResolution
        }

        os_log(
            "after: %{public}@",
            log: Self.log,
            type: .info,
            String(describing: view.matrixValue),
        )
        return event
    }
}
