// MIT License
// Copyright (c) 2021-2026 LinearMouse

@testable import PointerKit
import XCTest

final class HIDReportDescriptorParserTests: XCTestCase {
    func testParseSimpleMouseDescriptor() throws {
        let descriptor: [UInt8] = [
            0x05, 0x01, // Usage Page (Generic Desktop)
            0x09, 0x02, // Usage (Mouse)
            0xA1, 0x01, // Collection (Application)
            0x05, 0x09, // Usage Page (Buttons)
            0x19, 0x01, // Usage Minimum (1)
            0x29, 0x03, // Usage Maximum (3)
            0x15, 0x00, // Logical Minimum (0)
            0x25, 0x01, // Logical Maximum (1)
            0x95, 0x03, // Report Count (3)
            0x75, 0x01, // Report Size (1)
            0x81, 0x02, // Input (Data, Variable, Absolute)
            0x95, 0x01, // Report Count (1)
            0x75, 0x05, // Report Size (5)
            0x81, 0x01, // Input (Constant) - padding
            0x05, 0x01, // Usage Page (Generic Desktop)
            0x09, 0x30, // Usage (X)
            0x09, 0x31, // Usage (Y)
            0x15, 0x81, // Logical Minimum (-127)
            0x25, 0x7F, // Logical Maximum (127)
            0x75, 0x08, // Report Size (8)
            0x95, 0x02, // Report Count (2)
            0x81, 0x06, // Input (Data, Variable, Relative)
            0xC0 // End Collection
        ]

        let parser = HIDReportDescriptorParser()
        let collections = try parser.parse(Data(descriptor))

        XCTAssertEqual(collections.count, 1)
        XCTAssertEqual(collections[0].type.kind, .application)

        // Pre-collection local items: Generic Desktop, Mouse
        XCTAssertEqual(collections[0].localItemSets.count, 1)
        XCTAssertEqual(collections[0].localItemSets[0].usagePages, [UsagePage(rawValue: 0x01)])
        XCTAssertEqual(collections[0].localItemSets[0].usages, [.single(0x02)])

        // Three Input fields inside the collection
        XCTAssertEqual(collections[0].children.count, 3)

        // First field: buttons
        if case let .field(buttonsField) = collections[0].children[0] {
            XCTAssertEqual(buttonsField.reportFieldDescriptorType, .Input)
            XCTAssertEqual(buttonsField.flag, 0x02)
            XCTAssertEqual(buttonsField.reportSize, 1)
            XCTAssertEqual(buttonsField.reportCount, 3)
            XCTAssertEqual(buttonsField.logicalMinimum, 0)
            XCTAssertEqual(buttonsField.logicalMaximum, 1)
            XCTAssertEqual(buttonsField.localItemSets.count, 1)
            XCTAssertEqual(buttonsField.localItemSets[0].usagePages, [UsagePage(rawValue: 0x09)])
            XCTAssertEqual(buttonsField.localItemSets[0].usages, [.closedRange(1 ... 3)])
        } else {
            XCTFail("Expected field")
        }

        // Second field: padding
        if case let .field(paddingField) = collections[0].children[1] {
            XCTAssertEqual(paddingField.reportFieldDescriptorType, .Input)
            XCTAssertEqual(paddingField.flag, 0x01)
            XCTAssertEqual(paddingField.reportSize, 5)
            XCTAssertEqual(paddingField.reportCount, 1)
            XCTAssertEqual(paddingField.localItemSets.count, 0)
        } else {
            XCTFail("Expected field")
        }

        // Third field: X/Y axes
        if case let .field(xyField) = collections[0].children[2] {
            XCTAssertEqual(xyField.reportFieldDescriptorType, .Input)
            XCTAssertEqual(xyField.flag, 0x06)
            XCTAssertEqual(xyField.reportSize, 8)
            XCTAssertEqual(xyField.reportCount, 2)
            XCTAssertEqual(xyField.logicalMinimum, -127)
            XCTAssertEqual(xyField.logicalMaximum, 127)
            XCTAssertEqual(xyField.localItemSets.count, 1)
            XCTAssertEqual(xyField.localItemSets[0].usagePages, [
                UsagePage(rawValue: 0x01),
                UsagePage(rawValue: 0x01),
            ])
            XCTAssertEqual(xyField.localItemSets[0].usages, [.single(0x30), .single(0x31)])
        } else {
            XCTFail("Expected field")
        }
    }

    func testParseKeyboardDescriptor() throws {
        let descriptor: [UInt8] = [
            0x05, 0x01, // Usage Page (Generic Desktop)
            0x09, 0x06, // Usage (Keyboard)
            0xA1, 0x01, // Collection (Application)
            0x05, 0x07, // Usage Page (Keyboard/Keypad)
            0x19, 0xE0, // Usage Minimum (224)
            0x29, 0xE7, // Usage Maximum (231)
            0x15, 0x00, // Logical Minimum (0)
            0x25, 0x01, // Logical Maximum (1)
            0x75, 0x01, // Report Size (1)
            0x95, 0x08, // Report Count (8)
            0x81, 0x02, // Input (Data, Variable, Absolute)
            0xC0 // End Collection
        ]

        let parser = HIDReportDescriptorParser()
        let collections = try parser.parse(Data(descriptor))

        XCTAssertEqual(collections.count, 1)
        XCTAssertEqual(collections[0].type.kind, .application)

        XCTAssertEqual(collections[0].localItemSets.count, 1)
        XCTAssertEqual(collections[0].localItemSets[0].usages, [.single(0x06)])

        XCTAssertEqual(collections[0].children.count, 1)
        if case let .field(field) = collections[0].children[0] {
            XCTAssertEqual(field.localItemSets[0].usagePages, [UsagePage(rawValue: 0x07)])
            XCTAssertEqual(field.localItemSets[0].usages, [.closedRange(0xE0 ... 0xE7)])
            XCTAssertEqual(field.logicalMinimum, 0)
            XCTAssertEqual(field.logicalMaximum, 1)
            XCTAssertEqual(field.reportSize, 1)
            XCTAssertEqual(field.reportCount, 8)
        } else {
            XCTFail("Expected field")
        }
    }

    func testParseNestedCollections() throws {
        let descriptor: [UInt8] = [
            0x05, 0x01, // Usage Page (Generic Desktop)
            0x09, 0x02, // Usage (Mouse)
            0xA1, 0x01, // Collection (Application)
            0x09, 0x01, // Usage (Pointer)
            0xA1, 0x00, // Collection (Physical)
            0x05, 0x09, // Usage Page (Buttons)
            0x19, 0x01, // Usage Minimum (1)
            0x29, 0x03, // Usage Maximum (3)
            0x81, 0x02, // Input (Data, Variable, Absolute)
            0xC0, // End Collection
            0xC0 // End Collection
        ]

        let parser = HIDReportDescriptorParser()
        let collections = try parser.parse(Data(descriptor))

        XCTAssertEqual(collections.count, 1)
        XCTAssertEqual(collections[0].type.kind, .application)

        // Outer collection local items: Generic Desktop, Mouse
        XCTAssertEqual(collections[0].localItemSets[0].usages, [.single(0x02)])

        // One child: the Physical collection
        XCTAssertEqual(collections[0].children.count, 1)
        guard case let .collection(physicalCollection) = collections[0].children[0] else {
            XCTFail("Expected nested collection")
            return
        }
        XCTAssertEqual(physicalCollection.type.kind, .physical)

        // Physical collection local items: Generic Desktop, Pointer
        XCTAssertEqual(physicalCollection.localItemSets[0].usages, [.single(0x01)])

        // Physical collection has one child: the buttons Input field
        XCTAssertEqual(physicalCollection.children.count, 1)
        guard case let .field(field) = physicalCollection.children[0] else {
            XCTFail("Expected field")
            return
        }
        XCTAssertEqual(field.reportFieldDescriptorType, .Input)
        XCTAssertEqual(field.localItemSets[0].usagePages, [UsagePage(rawValue: 0x09)])
        XCTAssertEqual(field.localItemSets[0].usages, [.closedRange(1 ... 3)])
    }

    func testUsagePageClassification() {
        XCTAssertEqual(UsagePage(rawValue: 0x01).kind, .genericDesktop)
        XCTAssertEqual(UsagePage(rawValue: 0x07).kind, .keyboardKeypad)
        XCTAssertEqual(UsagePage(rawValue: 0x09).kind, .buttons)
        XCTAssertEqual(UsagePage(rawValue: 0x0C).kind, .consumer)
        XCTAssertEqual(UsagePage(rawValue: 0xFF00).kind, .vendorDefined(0xFF00))
        XCTAssertEqual(UsagePage(rawValue: 0x13).kind, .reserved(0x13))
    }

    func testParseLongItem() throws {
        let descriptor: [UInt8] = [
            0x05, 0x01, // Usage Page (Generic Desktop)
            0x09, 0x02, // Usage (Mouse)
            0xA1, 0x01, // Collection (Application)
            0xFE, // Long item marker
            0x08, // Data size: 8 bytes
            0x00, // Tag
            0x01, 0x02, 0x03, 0x04, 0x05, 0x06, 0x07, 0x08, // 8 bytes of data
            0x05, 0x09, // Usage Page (Buttons)
            0x81, 0x02, // Input (Data, Variable, Absolute)
            0xC0 // End Collection
        ]

        let parser = HIDReportDescriptorParser()
        let collections = try parser.parse(Data(descriptor))

        XCTAssertEqual(collections.count, 1)
        XCTAssertEqual(collections[0].type.kind, .application)

        // Long item was skipped; the Input field after it should still be parsed
        XCTAssertEqual(collections[0].children.count, 1)
        if case let .field(field) = collections[0].children[0] {
            XCTAssertEqual(field.localItemSets.count, 0) // no local items
        } else {
            XCTFail("Expected field")
        }
    }

    func testParseLongItemTruncated() throws {
        let descriptor: [UInt8] = [
            0xFE, // Long item marker
            0x08, // Data size: 8 bytes
            0x00, // Tag
            0x01, 0x02, 0x03 // Only 3 bytes of data (truncated)
        ]

        let parser = HIDReportDescriptorParser()
        XCTAssertThrowsError(try parser.parse(Data(descriptor)))
    }

    func testParseSignedValues() throws {
        // Logical Minimum = -1, Logical Maximum = 1 (single byte)
        let descriptor: [UInt8] = [
            0x05, 0x01, // Usage Page (Generic Desktop)
            0x09, 0x30, // Usage (X)
            0xA1, 0x01, // Collection (Application)
            0x15, 0xFF, // Logical Minimum (-1 as signed 1-byte)
            0x25, 0x01, // Logical Maximum (1)
            0x75, 0x08, // Report Size (8)
            0x95, 0x01, // Report Count (1)
            0x81, 0x02, // Input
            0xC0 // End Collection
        ]

        let parser = HIDReportDescriptorParser()
        let collections = try parser.parse(Data(descriptor))

        if case let .field(field) = collections[0].children[0] {
            XCTAssertEqual(field.logicalMinimum, -1)
            XCTAssertEqual(field.logicalMaximum, 1)
        } else {
            XCTFail("Expected field")
        }
    }

    func testGlobalStatePushPop() throws {
        let descriptor: [UInt8] = [
            0x05, 0x01, // Usage Page (Generic Desktop)
            0x09, 0x02, // Usage (Mouse)
            0xA1, 0x01, // Collection (Application)
            0x75, 0x08, // Report Size (8)
            0x95, 0x01, // Report Count (1)
            0xA4, // Push
            0x75, 0x10, // Report Size (16)
            0x95, 0x02, // Report Count (2)
            0x81, 0x02, // Input (uses 16-bit, count 2)
            0xB4, // Pop
            0x81, 0x02, // Input (uses restored 8-bit, count 1)
            0xC0 // End Collection
        ]

        let parser = HIDReportDescriptorParser()
        let collections = try parser.parse(Data(descriptor))

        XCTAssertEqual(collections[0].children.count, 2)

        // First field after push: size 16, count 2
        if case let .field(first) = collections[0].children[0] {
            XCTAssertEqual(first.reportSize, 16)
            XCTAssertEqual(first.reportCount, 2)
        } else {
            XCTFail("Expected field")
        }

        // Second field after pop: restored size 8, count 1
        if case let .field(second) = collections[0].children[1] {
            XCTAssertEqual(second.reportSize, 8)
            XCTAssertEqual(second.reportCount, 1)
        } else {
            XCTFail("Expected field")
        }
    }

    func testDelimiterOpenClose() throws {
        let descriptor: [UInt8] = [
            0x05, 0x01, // Usage Page (Generic Desktop)
            0x09, 0x02, // Usage (Mouse)
            0xA1, 0x01, // Collection (Application)
            0xA9, 0x01, // Delimiter Open
            0x05, 0x09, // Usage Page (Buttons)
            0x19, 0x01, // Usage Minimum (1)
            0x29, 0x03, // Usage Maximum (3)
            0xA9, 0x00, // Delimiter Close
            0x19, 0x04, // Usage Minimum (4)
            0x29, 0x06, // Usage Maximum (6)
            0x75, 0x01, // Report Size (1)
            0x95, 0x06, // Report Count (6)
            0x81, 0x02, // Input
            0xC0 // End Collection
        ]

        let parser = HIDReportDescriptorParser()
        let collections = try parser.parse(Data(descriptor))

        if case let .field(field) = collections[0].children[0] {
            // Delimiter creates an additional local item set
            XCTAssertEqual(field.localItemSets.count, 2)
            // First set from delimiter: buttons 1-3
            XCTAssertEqual(field.localItemSets[0].usages, [.closedRange(1 ... 3)])
            // Second set after close: buttons 4-6
            XCTAssertEqual(field.localItemSets[1].usages, [.closedRange(4 ... 6)])
        } else {
            XCTFail("Expected field")
        }
    }

    func testReportFieldDescriptorWithoutCollectionThrows() {
        let descriptor: [UInt8] = [
            0x05, 0x01, // Usage Page (Generic Desktop)
            0x81, 0x02 // Input outside any collection
        ]

        let parser = HIDReportDescriptorParser()
        XCTAssertThrowsError(try parser.parse(Data(descriptor))) { error in
            XCTAssertTrue(error is HIDReportDescriptorParserError)
            if let parserError = error as? HIDReportDescriptorParserError {
                XCTAssertEqual(parserError, .reportFieldDescriptorWithoutCollection)
            }
        }
    }

    func testUnexpectedEndCollectionThrows() {
        let descriptor: [UInt8] = [
            0xC0 // End Collection with no open collection
        ]

        let parser = HIDReportDescriptorParser()
        XCTAssertThrowsError(try parser.parse(Data(descriptor))) { error in
            XCTAssertTrue(error is HIDReportDescriptorParserError)
            if let parserError = error as? HIDReportDescriptorParserError {
                XCTAssertEqual(parserError, .unexpectedEndCollection)
            }
        }
    }

    func testDelimiterClosedBeforeOpenThrows() {
        let descriptor: [UInt8] = [
            0x05, 0x01, // Usage Page (Generic Desktop)
            0x09, 0x02, // Usage (Mouse)
            0xA1, 0x01, // Collection (Application)
            0xA9, 0x00, // Delimiter Close without Open
            0xC0 // End Collection
        ]

        let parser = HIDReportDescriptorParser()
        XCTAssertThrowsError(try parser.parse(Data(descriptor))) { error in
            XCTAssertTrue(error is HIDReportDescriptorParserError)
            if let parserError = error as? HIDReportDescriptorParserError {
                XCTAssertEqual(parserError, .delimiterClosedBeforeOpen)
            }
        }
    }

    func testUsagePageBetweenUsageRangeThrows() {
        let descriptor: [UInt8] = [
            0x05, 0x01, // Usage Page (Generic Desktop)
            0x19, 0x01, // Usage Minimum (1)
            0x05, 0x09, // Usage Page (Buttons) — illegal between min/max
            0x29, 0x03, // Usage Maximum (3)
        ]

        let parser = HIDReportDescriptorParser()
        XCTAssertThrowsError(try parser.parse(Data(descriptor))) { error in
            XCTAssertTrue(error is HIDReportDescriptorParserError)
            if let parserError = error as? HIDReportDescriptorParserError {
                XCTAssertEqual(parserError, .usagePageBetweenUsageRange)
            }
        }
    }

    func testOutputAndFeatureFields() throws {
        let descriptor: [UInt8] = [
            0x05, 0x01, // Usage Page (Generic Desktop)
            0x09, 0x02, // Usage (Mouse)
            0xA1, 0x01, // Collection (Application)
            0x75, 0x08, // Report Size (8)
            0x95, 0x01, // Report Count (1)
            0x91, 0x02, // Output
            0xB1, 0x02, // Feature
            0xC0 // End Collection
        ]

        let parser = HIDReportDescriptorParser()
        let collections = try parser.parse(Data(descriptor))

        XCTAssertEqual(collections[0].children.count, 2)

        if case let .field(outputField) = collections[0].children[0] {
            XCTAssertEqual(outputField.reportFieldDescriptorType, .Output)
        } else {
            XCTFail("Expected field")
        }

        if case let .field(featureField) = collections[0].children[1] {
            XCTAssertEqual(featureField.reportFieldDescriptorType, .Feature)
        } else {
            XCTFail("Expected field")
        }
    }

    func testReportID() throws {
        let descriptor: [UInt8] = [
            0x05, 0x01, // Usage Page (Generic Desktop)
            0x09, 0x02, // Usage (Mouse)
            0xA1, 0x01, // Collection (Application)
            0x85, 0x03, // Report ID (3)
            0x75, 0x08, // Report Size (8)
            0x95, 0x01, // Report Count (1)
            0x81, 0x02, // Input
            0xC0 // End Collection
        ]

        let parser = HIDReportDescriptorParser()
        let collections = try parser.parse(Data(descriptor))

        if case let .field(field) = collections[0].children[0] {
            XCTAssertEqual(field.reportID, 3)
        } else {
            XCTFail("Expected field")
        }
    }

    func testPhysicalAndUnitItems() throws {
        let descriptor: [UInt8] = [
            0x05, 0x01, // Usage Page (Generic Desktop)
            0x09, 0x30, // Usage (X)
            0xA1, 0x01, // Collection (Application)
            0x35, 0x00, // Physical Minimum (0)
            0x45, 0x00, // Physical Maximum (0)
            0x55, 0x00, // Unit Exponent (0)
            0x65, 0x00, // Unit (0)
            0x75, 0x08, // Report Size (8)
            0x95, 0x01, // Report Count (1)
            0x81, 0x02, // Input
            0xC0 // End Collection
        ]

        let parser = HIDReportDescriptorParser()
        let collections = try parser.parse(Data(descriptor))

        if case let .field(field) = collections[0].children[0] {
            XCTAssertEqual(field.physicalMinimum, 0)
            XCTAssertEqual(field.physicalMaximum, 0)
            XCTAssertEqual(field.unitExponent, 0)
            XCTAssertEqual(field.unit, 0)
        } else {
            XCTFail("Expected field")
        }
    }

    func testMultipleTopLevelCollections() throws {
        let descriptor: [UInt8] = [
            0x05, 0x01, // Usage Page (Generic Desktop)
            0x09, 0x02, // Usage (Mouse)
            0xA1, 0x01, // Collection (Application)
            0xC0, // End Collection
            0x05, 0x0C, // Usage Page (Consumer)
            0x09, 0x01, // Usage (Consumer Control)
            0xA1, 0x01, // Collection (Application)
            0xC0 // End Collection
        ]

        let parser = HIDReportDescriptorParser()
        let collections = try parser.parse(Data(descriptor))

        XCTAssertEqual(collections.count, 2)

        XCTAssertEqual(collections[0].type.kind, .application)
        XCTAssertEqual(collections[0].localItemSets[0].usages, [.single(0x02)])

        XCTAssertEqual(collections[1].type.kind, .application)
        XCTAssertEqual(collections[1].localItemSets[0].usagePages, [UsagePage(rawValue: 0x0C)])
        XCTAssertEqual(collections[1].localItemSets[0].usages, [.single(0x01)])
    }
}
