typealias ReportDescriptor = [Collection]

struct Collection {
    let type: CollectionType
    let localItemSets: [LocalItemSet]
    var children: [ReportDescriptorElement] = []

    init (type: CollectionType, localItemSets: [LocalItemSet]) {
        self.type = type
        self.localItemSets = localItemSets
    }
}

struct CollectionType: RawRepresentable, Equatable, Hashable {
    let rawValue: UInt8

    enum Kind: Equatable, Hashable {
        case physical
        case application
        case logical
        case report
        case namedArray
        case usageSwitch
        case usageModifier
        case reserved(UInt8)
        case vendorDefined(UInt8)
    }
}

enum ReportDescriptorElement {
    case collection(Collection)
    case field(ReportFieldDescriptor)
}

enum ItemType: UInt8 {
    case main = 0
    case global = 1
    case local = 2
    case reserved = 3
}

struct ItemPrefix {
    let size: UInt8
    let type: ItemType
    let tag: UInt8

    init?(byte: UInt8) {
        let bSize = byte & 0x03
        let bType = (byte >> 2) & 0x03
        let bTag = (byte >> 4) & 0x0F

        let itemType = ItemType(rawValue: bType)! // expected to not fail

        size = bSize
        type = itemType
        tag = bTag
    }

    var dataLength: Int {
        switch size {
        case 0: return 0
        case 1: return 1
        case 2: return 2
        case 3: return 4
        default: return 0
        }
    }
}

struct ReportFieldDescriptor {
    let reportFieldDescriptorType: ReportFieldDescriptorType
    let flag: UInt32
    let localItemSets: [LocalItemSet]
    let logicalMinimum: Int32
    let logicalMaximum: Int32
    let physicalMinimum: Int32
    let physicalMaximum: Int32
    let unitExponent: Int32
    let unit: UInt32
    let reportSize: UInt32
    let reportID: UInt8
    let reportCount: UInt32
}

enum ReportFieldDescriptorType: Equatable {
    case Input
    case Output
    case Feature
}

struct LocalItemSet {
    var usagePages: [UsagePage] = []
    var usages: [SequenceItem<UInt32>] = []
    var designators: [SequenceItem<UInt32>] = []
    var stringIndices: [SequenceItem<UInt32>] = []
    var reserved: [ReservedItem] = []
}

enum SequenceItem<T: BinaryInteger>: Equatable {
    case single(T)
    case closedRange(ClosedRange<T>)
}

struct ReservedItem {
    let itemPrefix: ItemPrefix
    let data: UInt32

    init(itemPrefix:ItemPrefix, data: UInt32){
        self.itemPrefix = itemPrefix
        self.data = data
    }
}

struct UsagePage: RawRepresentable, Equatable, Hashable {
    let rawValue: UInt16

    enum Kind: Hashable, Equatable {
        case undefined
        case genericDesktop
        case simulationControls
        case vrControls
        case sportControls
        case gameControls
        case genericDeviceControls
        case keyboardKeypad
        case leds
        case buttons
        case ordinal
        case telephonyDevice
        case consumer
        case digitizers
        case haptics
        case physicalInputDevice
        case unicode
        case soc
        case eyeAndHeadTrackers
        case auxiliaryDisplay
        case sensors
        case medicalInstrument
        case brailleDisplay
        case lightingAndIllumination
        case monitor
        case monitorEnumerated
        case vesaVirtualControls
        case power
        case batterySystem
        case barCodeScanner
        case scale
        case magneticStripeReader
        case cameraControl
        case arcade
        case gamingDevice
        case fidoAlliance
        case reserved(UInt16)
        case vendorDefined(UInt16)
    }
}

extension CollectionType {
    var kind: Kind {
        switch self.rawValue {
        case 0x00:.physical 
        case 0x01:.application 
        case 0x02:.logical 
        case 0x03:.report 
        case 0x04:.namedArray 
        case 0x05:.usageSwitch 
        case 0x06:.usageModifier 
        case 0x80...:.vendorDefined(rawValue)
        default:.reserved(rawValue)
        }
    }
}

extension UsagePage {
    var kind: Kind {
        switch self.rawValue {
        case 0x00:.undefined
        case 0x01:.genericDesktop
        case 0x02:.simulationControls
        case 0x03:.vrControls
        case 0x04:.sportControls
        case 0x05:.gameControls
        case 0x06:.genericDeviceControls
        case 0x07:.keyboardKeypad
        case 0x08:.leds
        case 0x09:.buttons
        case 0x0A:.ordinal
        case 0x0B:.telephonyDevice
        case 0x0C:.consumer
        case 0x0D:.digitizers
        case 0x0E:.haptics
        case 0x0F:.physicalInputDevice
        case 0x10:.unicode
        case 0x11:.soc
        case 0x12:.eyeAndHeadTrackers
        case 0x14:.auxiliaryDisplay
        case 0x20:.sensors
        case 0x40:.medicalInstrument
        case 0x41:.brailleDisplay
        case 0x59:.lightingAndIllumination
        case 0x80:.monitor
        case 0x81:.monitorEnumerated
        case 0x82:.vesaVirtualControls
        case 0x84:.power
        case 0x85:.batterySystem
        case 0x8C:.barCodeScanner
        case 0x8D:.scale
        case 0x8E:.magneticStripeReader
        case 0x90:.cameraControl
        case 0x91:.arcade
        case 0x92:.gamingDevice
        case 0xF1D0:.fidoAlliance
        case 0xFF00...: .vendorDefined(rawValue)
        default: .reserved(rawValue)
        }
    }
}
