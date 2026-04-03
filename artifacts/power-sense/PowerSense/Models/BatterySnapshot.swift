import Foundation
import CoreData

// MARK: - Battery Snapshot (CoreData-backed)

@objc(BatterySnapshot)
public class BatterySnapshot: NSManagedObject {}

extension BatterySnapshot {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<BatterySnapshot> {
        return NSFetchRequest<BatterySnapshot>(entityName: "BatterySnapshot")
    }

    @NSManaged public var timestamp: Date
    @NSManaged public var percentage: Double
    @NSManaged public var isCharging: Bool
    @NSManaged public var estimatedWatts: Double
    @NSManaged public var voltage: Double
    @NSManaged public var amperage: Double
    @NSManaged public var temperature: Double
}

extension BatterySnapshot: Identifiable {
    public var id: NSManagedObjectID { objectID }
}

// MARK: - In-memory snapshot for UI (not CoreData)

struct BatteryDataPoint: Identifiable, Equatable {
    let id: UUID
    let timestamp: Date
    let percentage: Double
    let isCharging: Bool
    let estimatedWatts: Double
    let voltage: Double
    let amperage: Double
    let temperature: Double
    /// True when running on iOS Simulator where battery data is unavailable.
    /// `batteryLevel` returns -1 on Simulator; this flag lets the UI show a "(Simulator)" label
    /// instead of showing 0% and triggering low-battery alerts.
    let isSimulator: Bool

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        percentage: Double,
        isCharging: Bool,
        estimatedWatts: Double = 0,
        voltage: Double = 0,
        amperage: Double = 0,
        temperature: Double = 0,
        isSimulator: Bool = false
    ) {
        self.id = id
        self.timestamp = timestamp
        self.percentage = percentage
        self.isCharging = isCharging
        self.estimatedWatts = estimatedWatts
        self.voltage = voltage
        self.amperage = amperage
        self.temperature = temperature
        self.isSimulator = isSimulator
    }

    init(from managed: BatterySnapshot) {
        self.id = UUID()
        self.timestamp = managed.timestamp
        self.percentage = managed.percentage
        self.isCharging = managed.isCharging
        self.estimatedWatts = managed.estimatedWatts
        self.voltage = managed.voltage
        self.amperage = managed.amperage
        self.temperature = managed.temperature
        self.isSimulator = false
    }
}

// MARK: - App Session Model

@objc(AppSession)
public class AppSession: NSManagedObject {}

extension AppSession {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<AppSession> {
        return NSFetchRequest<AppSession>(entityName: "AppSession")
    }

    @NSManaged public var sessionId: UUID
    @NSManaged public var startTime: Date
    @NSManaged public var endTime: Date?
    @NSManaged public var estimatedDrainPercent: Double
    @NSManaged public var durationSeconds: Double
    @NSManaged public var deviceModel: String
}

extension AppSession: Identifiable {
    public var id: NSManagedObjectID { objectID }
}

// MARK: - Charge State

enum ChargeState: String, Equatable {
    case charging = "Charging"
    case discharging = "Discharging"
    case full = "Full"
    case unknown = "Unknown"

    var systemImageName: String {
        switch self {
        case .charging: return "bolt.fill"
        case .discharging: return "battery.25"
        case .full: return "battery.100.bolt"
        case .unknown: return "questionmark.circle"
        }
    }
}

// MARK: - Power Metrics

struct PowerMetrics: Equatable {
    let cpuWatts: Double
    let gpuWatts: Double
    let totalSystemWatts: Double
    let batteryWatts: Double
    let timestamp: Date

    static let zero = PowerMetrics(
        cpuWatts: 0, gpuWatts: 0, totalSystemWatts: 0, batteryWatts: 0, timestamp: Date()
    )

    var isEstimated: Bool { true }
}

struct PowerDataPoint: Identifiable {
    let id: UUID
    let timestamp: Date
    let watts: Double
    let source: String

    init(id: UUID = UUID(), timestamp: Date = Date(), watts: Double, source: String) {
        self.id = id
        self.timestamp = timestamp
        self.watts = watts
        self.source = source
    }
}
