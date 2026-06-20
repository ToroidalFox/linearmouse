enum HIDReportDescriptorParserError: Error, Equatable {
    case truncatedData
    case invalidItemPrefix(UInt8)
    case usagePageBetweenUsageRange
    case unexpectedEndCollection
    case delimiterClosedBeforeOpen
    case reportFieldDescriptorWithoutCollection
}
