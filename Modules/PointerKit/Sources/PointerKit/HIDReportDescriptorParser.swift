// Based on https://www.usb.org/sites/default/files/hid1_11.pdf
//
// ## Summary
// Report Descriptor is an array of _items_.
// Think of _item_ as one instruction that manipulates parser to build a bit format of reports. e.g. How many bits do you need to represent button states?
// There are three types of items: Main, Global and Local. Global and Local items modify `GlobalState` and `LocalState`.
// Main items are the _main instructions_.
// Item can be short or long. As long items are reserved or vendor defined, we can just skip all long items.

import Foundation

enum ParsedItem {
    case main(MainItem)
    case global(GlobalItem)
    case local(LocalItem)
    case reserved
}

enum MainItem {
    case input(flags: UInt32)
    case output(flags: UInt32)
    case feature(flags: UInt32)
    case collection(CollectionType)
    case endCollection
    case reserved(UInt32)
}

enum GlobalItem {
    case usagePage(UsagePage)
    case logicalMinimum(Int32)
    case logicalMaximum(Int32)
    case physicalMinimum(Int32)
    case physicalMaximum(Int32)
    case unitExponent(Int32)
    case unit(UInt32)
    case reportSize(UInt32)
    case reportID(UInt8)
    case reportCount(UInt32)
    case push
    case pop
}

enum LocalItem {
    case usage(UInt32)
    case usageMinimum(UInt32)
    case usageMaximum(UInt32)
    case designatorIndex(UInt32)
    case designatorMinimum(UInt32)
    case designatorMaximum(UInt32)
    case stringIndex(UInt32)
    case stringMinimum(UInt32)
    case stringMaximum(UInt32)
    case delimiter(UInt32)
    case reserved(UInt32)
}

struct GlobalState {
    var usagePage: UsagePage = .init(rawValue: 0)
    var logicalMinimum: Int32 = 0
    var logicalMaximum: Int32 = 0
    var physicalMinimum: Int32 = 0
    var physicalMaximum: Int32 = 0
    var unitExponent: Int32 = 0
    var unit: UInt32 = 0
    var reportSize: UInt32 = 0
    var reportID: UInt8 = 0
    var reportCount: UInt32 = 0
}

class HIDReportDescriptorParser {
    private var globalState = GlobalState()
    private var localItemSets: [LocalItemSet] = []
    private var globalStateStack: [GlobalState] = []
    private var collectionStack: [Collection] = []
    private var reportDescriptor: ReportDescriptor = []

    private var usageMinimum: UInt32?
    private var usageMaximum: UInt32?
    private var designatorMinimum: UInt32?
    private var designatorMaximum: UInt32?
    private var stringIndexMinimum: UInt32?
    private var stringIndexMaximum: UInt32?

    private var localItemSetOpen = false
    private var shouldStartNewLocalItemSet = true

    func parse(_ data: Data) throws -> ReportDescriptor {
        var offset = 0

        while offset < data.count {
            let byte = data[offset]

            if byte == 0xFE { // All long items start with 0xFE
                try parseLongItem(data: data, offset: &offset)
            } else {
                try parseShortItem(data: data, offset: &offset)
            }
        }

        return reportDescriptor
    }

    private func parseLongItem(data: Data, offset: inout Int) throws {
        guard offset + 1 < data.count else {
            throw HIDReportDescriptorParserError.truncatedData
        }

        let longDataSize = Int(UInt(data[offset + 1]))

        guard offset + 3 + longDataSize <= data.count else {
            throw HIDReportDescriptorParserError.truncatedData
        }

        offset += 3 + longDataSize
    }

    private func parseShortItem(data: Data, offset: inout Int) throws {
        guard let prefix = ItemPrefix(byte: data[offset]) else {
            throw HIDReportDescriptorParserError.invalidItemPrefix(data[offset])
        }
        offset += 1

        let dataLength = prefix.dataLength
        guard offset + dataLength <= data.count else {
            throw HIDReportDescriptorParserError.truncatedData
        }

        let itemData = data[offset ..< (offset + dataLength)]
        offset += dataLength

        switch prefix.type {
        case .main:
            try parseMainItem(prefix: prefix, data: itemData)
        case .global:
            try parseGlobalItem(prefix: prefix, data: itemData)
        case .local:
            try parseLocalItem(prefix: prefix, data: itemData)
        case .reserved:
            break
        }
    }

    private func parseMainItem(prefix: ItemPrefix, data: Data) throws {
        localItemSetOpen = false
        shouldStartNewLocalItemSet = true
        let tag = prefix.tag
        switch tag {
        case 0x8: // Input
            guard !collectionStack.isEmpty else {
                throw HIDReportDescriptorParserError.reportFieldDescriptorWithoutCollection
            }
            let value = parseUnsignedValue(data: data, length: prefix.dataLength)
            let newField = ReportFieldDescriptor(
                reportFieldDescriptorType: ReportFieldDescriptorType.Input,
                flag: value,
                localItemSets: localItemSets,
                logicalMinimum: globalState.logicalMinimum,
                logicalMaximum: globalState.logicalMaximum,
                physicalMinimum: globalState.physicalMinimum,
                physicalMaximum: globalState.physicalMaximum,
                unitExponent: globalState.unitExponent,
                unit: globalState.unit,
                reportSize: globalState.reportSize,
                reportID: globalState.reportID,
                reportCount: globalState.reportCount
            )
            collectionStack[collectionStack.indices.last!].children.append(ReportDescriptorElement.field(newField))
            localItemSets = []
        case 0x9: // Output
            guard !collectionStack.isEmpty else {
                throw HIDReportDescriptorParserError.reportFieldDescriptorWithoutCollection
            }
            let value = parseUnsignedValue(data: data, length: prefix.dataLength)
            let newField = ReportFieldDescriptor(
                reportFieldDescriptorType: ReportFieldDescriptorType.Output,
                flag: value,
                localItemSets: localItemSets,
                logicalMinimum: globalState.logicalMinimum,
                logicalMaximum: globalState.logicalMaximum,
                physicalMinimum: globalState.physicalMinimum,
                physicalMaximum: globalState.physicalMaximum,
                unitExponent: globalState.unitExponent,
                unit: globalState.unit,
                reportSize: globalState.reportSize,
                reportID: globalState.reportID,
                reportCount: globalState.reportCount
            )
            collectionStack[collectionStack.indices.last!].children.append(ReportDescriptorElement.field(newField))
            localItemSets = []
        case 0xB: // Feature
            guard !collectionStack.isEmpty else {
                throw HIDReportDescriptorParserError.reportFieldDescriptorWithoutCollection
            }
            let value = parseUnsignedValue(data: data, length: prefix.dataLength)
            let newField = ReportFieldDescriptor(
                reportFieldDescriptorType: ReportFieldDescriptorType.Feature,
                flag: value,
                localItemSets: localItemSets,
                logicalMinimum: globalState.logicalMinimum,
                logicalMaximum: globalState.logicalMaximum,
                physicalMinimum: globalState.physicalMinimum,
                physicalMaximum: globalState.physicalMaximum,
                unitExponent: globalState.unitExponent,
                unit: globalState.unit,
                reportSize: globalState.reportSize,
                reportID: globalState.reportID,
                reportCount: globalState.reportCount
            )
            collectionStack[collectionStack.indices.last!].children.append(ReportDescriptorElement.field(newField))
            localItemSets = []
        case 0xA: // Start Collection
            let value = parseUnsignedValue(data: data, length: prefix.dataLength)
            collectionStack.append(Collection(type: CollectionType(rawValue: UInt8(value)), localItemSets: localItemSets))
            localItemSets = []
        case 0xC: // End Collection
            guard !collectionStack.isEmpty else {
                throw HIDReportDescriptorParserError.unexpectedEndCollection
            }
            let endedCollection = collectionStack.removeLast()
            if collectionStack.isEmpty {
                reportDescriptor.append(endedCollection)
            } else {
                collectionStack[collectionStack.indices.last!].children.append(ReportDescriptorElement.collection(endedCollection))
            }
            localItemSets = []
        default: // Reserved
            break
        }
    }

    private func parseGlobalItem(prefix: ItemPrefix, data: Data) throws {
        let tag = prefix.tag
        switch tag {
        case 0x0: // Usage Page
            if usageMinimum != nil || usageMaximum != nil {
                throw HIDReportDescriptorParserError.usagePageBetweenUsageRange
            }
            let value = parseUnsignedValue(data: data, length: prefix.dataLength)
            globalState.usagePage = UsagePage(rawValue: UInt16(value))
        case 0x1: // Logical Minimum
            let value = parseSignedValue(data: data, length: prefix.dataLength)
            globalState.logicalMinimum = value
        case 0x2: // Logical Maximum
            let value = parseSignedValue(data: data, length: prefix.dataLength)
            globalState.logicalMaximum = value
        case 0x3: // Physical Minimum
            let value = parseSignedValue(data: data, length: prefix.dataLength)
            globalState.physicalMinimum = value
        case 0x4: // Physical Maximum
            let value = parseSignedValue(data: data, length: prefix.dataLength)
            globalState.physicalMaximum = value
        case 0x5: // Unit Exponent
            let value = parseSignedValue(data: data, length: prefix.dataLength)
            globalState.unitExponent = value
        case 0x6: // Unit
            let value = parseUnsignedValue(data: data, length: prefix.dataLength)
            globalState.unit = value
        case 0x7: // Report Size
            let value = parseUnsignedValue(data: data, length: prefix.dataLength)
            globalState.reportSize = value
        case 0x8: // Report ID
            let value = parseUnsignedValue(data: data, length: prefix.dataLength)
            globalState.reportID = UInt8(value)
        case 0x9: // Report Count
            let value = parseUnsignedValue(data: data, length: prefix.dataLength)
            globalState.reportCount = value
        case 0xA: // Push
            globalStateStack.append(globalState)
        case 0xB: // Pop
            if let lastSaved = globalStateStack.last {
                globalState = lastSaved
                globalStateStack.removeLast()
            }
        default: // Skip Reserved
            break
        }
    }

    private func parseLocalItem(prefix: ItemPrefix, data: Data) throws {
        let tag = prefix.tag

        if tag <= 0x9 {
            if localItemSets.isEmpty || shouldStartNewLocalItemSet {
                localItemSets.append(LocalItemSet())
                shouldStartNewLocalItemSet = false
            }
        }
        switch tag {
        case 0x0: // Usage
            let lastIndex = localItemSets.indices.last!

            let value = parseUnsignedValue(data: data, length: prefix.dataLength)
            localItemSets[lastIndex].usagePages.append(globalState.usagePage)
            localItemSets[lastIndex].usages.append(SequenceItem.single(value))
        case 0x1: // Usage Minimum
            let lastIndex = localItemSets.indices.last!

            usageMinimum = parseUnsignedValue(data: data, length: prefix.dataLength)
            if usageMaximum != nil {
                localItemSets[lastIndex].usagePages.append(globalState.usagePage)
                localItemSets[lastIndex].usages.append(SequenceItem.closedRange(usageMinimum! ... usageMaximum!))
                usageMinimum = nil
                usageMaximum = nil
            }
        case 0x2: // Usage Maximum
            let lastIndex = localItemSets.indices.last!

            usageMaximum = parseUnsignedValue(data: data, length: prefix.dataLength)
            if usageMinimum != nil {
                localItemSets[lastIndex].usagePages.append(globalState.usagePage)
                localItemSets[lastIndex].usages.append(SequenceItem.closedRange(usageMinimum! ... usageMaximum!))
                usageMinimum = nil
                usageMaximum = nil
            }
        case 0x3: // Designator Index
            let lastIndex = localItemSets.indices.last!

            let value = parseUnsignedValue(data: data, length: prefix.dataLength)
            localItemSets[lastIndex].designators.append(SequenceItem.single(value))
        case 0x4: // Designator Minumum
            let lastIndex = localItemSets.indices.last!
            designatorMinimum = parseUnsignedValue(data: data, length: prefix.dataLength)
            if designatorMaximum != nil {
                localItemSets[lastIndex].designators.append(SequenceItem.closedRange(designatorMinimum! ... designatorMaximum!))
                designatorMinimum = nil
                designatorMaximum = nil
            }
        case 0x5: // Designator Maximum
            let lastIndex = localItemSets.indices.last!

            designatorMaximum = parseUnsignedValue(data: data, length: prefix.dataLength)
            if designatorMinimum != nil {
                localItemSets[lastIndex].designators.append(SequenceItem.closedRange(designatorMinimum! ... designatorMaximum!))
                designatorMinimum = nil
                designatorMaximum = nil
            }
        case 0x7: // String Index
            let lastIndex = localItemSets.indices.last!

            let value = parseUnsignedValue(data: data, length: prefix.dataLength)
            localItemSets[lastIndex].stringIndices.append(SequenceItem.single(value))
        case 0x8: // String Minimum
            let lastIndex = localItemSets.indices.last!

            stringIndexMinimum = parseUnsignedValue(data: data, length: prefix.dataLength)
            if stringIndexMaximum != nil {
                localItemSets[lastIndex].stringIndices.append(SequenceItem.closedRange(stringIndexMinimum! ... stringIndexMaximum!))
                stringIndexMinimum = nil
                stringIndexMaximum = nil
            }
        case 0x9: // String Maximum
            let lastIndex = localItemSets.indices.last!

            stringIndexMaximum = parseUnsignedValue(data: data, length: prefix.dataLength)
            if stringIndexMinimum != nil {
                localItemSets[lastIndex].stringIndices.append(SequenceItem.closedRange(stringIndexMinimum! ... stringIndexMaximum!))
                stringIndexMinimum = nil
                stringIndexMaximum = nil
            }
        case 0xA: // Delimiter
            let value = parseUnsignedValue(data: data, length: prefix.dataLength)
            if value != 0 { // Delimiter Open
                localItemSets.append(LocalItemSet())
                localItemSetOpen = true
                shouldStartNewLocalItemSet = false
            } else { // Delimiter Close
                if localItemSetOpen == false {
                    throw HIDReportDescriptorParserError.delimiterClosedBeforeOpen
                }

                localItemSetOpen = false
                shouldStartNewLocalItemSet = true
            }
        default: // Skip Reserved
            break
        }
    }
}

private func parseUnsignedValue(data: Data, length: Int) -> UInt32 {
    guard !data.isEmpty else {
        return 0
    }

    return data.withUnsafeBytes { raw in
        switch length {
        case 1:
            return UInt32(raw.loadUnaligned(as: UInt8.self))
        case 2:
            return UInt32(raw.loadUnaligned(as: UInt16.self))
        case 4:
            return UInt32(raw.loadUnaligned(as: UInt32.self))
        default:
            return 0
        }
    }
}

private func parseSignedValue(data: Data, length: Int) -> Int32 {
    guard !data.isEmpty else {
        return 0
    }

    return data.withUnsafeBytes { raw in
        switch length {
        case 1:
            return Int32(raw.loadUnaligned(as: Int8.self))
        case 2:
            return Int32(raw.loadUnaligned(as: Int16.self))
        case 4:
            return Int32(raw.loadUnaligned(as: Int32.self))
        default:
            return 0
        }
    }
}
