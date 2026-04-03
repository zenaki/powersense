import Foundation
import Combine

// MARK: - Battery Service Protocol

protocol BatteryServiceProtocol: AnyObject {
    var batteryPublisher: AnyPublisher<BatteryDataPoint, Never> { get }
    func startMonitoring()
    func stopMonitoring()
}

// MARK: - Power Service Protocol

protocol PowerServiceProtocol: AnyObject {
    var powerPublisher: AnyPublisher<PowerMetrics, Never> { get }
    var isRealPowerData: Bool { get }
    func startMonitoring()
    func stopMonitoring()
}
