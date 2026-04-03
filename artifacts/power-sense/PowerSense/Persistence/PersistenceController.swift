import CoreData
import Foundation

class PersistenceController {
    static let shared = PersistenceController()

    let container: NSPersistentContainer

    private init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "PowerSense")

        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }

        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("CoreData store failed to load: \(error), \(error.userInfo)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    var context: NSManagedObjectContext { container.viewContext }

    func backgroundContext() -> NSManagedObjectContext {
        container.newBackgroundContext()
    }

    func save() {
        let context = container.viewContext
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                let nsError = error as NSError
                print("CoreData save error: \(nsError), \(nsError.userInfo)")
            }
        }
    }

    // MARK: - Save Battery Snapshot

    func saveBatterySnapshot(_ dataPoint: BatteryDataPoint) {
        let context = backgroundContext()
        context.perform {
            let snapshot = BatterySnapshot(context: context)
            snapshot.timestamp = dataPoint.timestamp
            snapshot.percentage = dataPoint.percentage
            snapshot.isCharging = dataPoint.isCharging
            snapshot.estimatedWatts = dataPoint.estimatedWatts
            snapshot.voltage = dataPoint.voltage
            snapshot.amperage = dataPoint.amperage
            snapshot.temperature = dataPoint.temperature
            do {
                try context.save()
            } catch {
                print("Failed to save battery snapshot: \(error)")
            }
        }
    }

    // MARK: - Fetch Battery Snapshots

    func fetchRecentSnapshots(limit: Int = 200) -> [BatteryDataPoint] {
        let request = BatterySnapshot.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \BatterySnapshot.timestamp, ascending: false)]
        request.fetchLimit = limit
        do {
            let results = try context.fetch(request)
            return results.map { BatteryDataPoint(from: $0) }.reversed()
        } catch {
            print("Fetch snapshots error: \(error)")
            return []
        }
    }

    // MARK: - Prune old data (keep last 7 days)

    func pruneOldSnapshots() {
        let cutoff = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        let request: NSFetchRequest<NSFetchRequestResult> = BatterySnapshot.fetchRequest()
        request.predicate = NSPredicate(format: "timestamp < %@", cutoff as NSDate)
        let deleteRequest = NSBatchDeleteRequest(fetchRequest: request)
        do {
            try container.viewContext.execute(deleteRequest)
            save()
        } catch {
            print("Prune error: \(error)")
        }
    }
}

// MARK: - Preview support

extension PersistenceController {
    static var preview: PersistenceController = {
        let controller = PersistenceController(inMemory: true)
        let ctx = controller.context
        for i in 0..<20 {
            let snap = BatterySnapshot(context: ctx)
            snap.timestamp = Date().addingTimeInterval(Double(-i * 300))
            snap.percentage = max(5, 90 - Double(i) * 2.5)
            snap.isCharging = false
            snap.estimatedWatts = Double.random(in: 3...12)
            snap.voltage = 12.5
            snap.amperage = -0.8
            snap.temperature = 35
        }
        try? ctx.save()
        return controller
    }()
}
