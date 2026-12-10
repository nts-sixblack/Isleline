import Foundation
import IOKit.ps

struct BatteryStatus: Equatable {
    let fraction: Double
    let charging: Bool
    let pluggedIn: Bool
    let minutes: Int?

    var isLow: Bool { !pluggedIn && fraction <= 0.2 }
    var percentage: String { fraction.formatted(.percent.precision(.fractionLength(0))) }
    var symbol: String {
        if charging { return "battery.100percent.bolt" }
        if fraction <= 0.2 { return "battery.0percent" }
        if fraction <= 0.4 { return "battery.25percent" }
        if fraction <= 0.65 { return "battery.50percent" }
        if fraction <= 0.9 { return "battery.75percent" }
        return "battery.100percent"
    }

    var detail: String {
        if pluggedIn && !charging { return String(localized: "Power adapter connected") }
        if let minutes, minutes > 0 {
            let duration = Duration.seconds(minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
            return charging ? String(localized: "\(duration) until full") : String(localized: "\(duration) remaining")
        }
        return charging ? String(localized: "Charging") : String(localized: "On battery power")
    }
}

@MainActor
final class PowerMonitor {
    private var source: CFRunLoopSource?
    private var callback: ((BatteryStatus?) -> Void)?

    func start(onChange: @escaping (BatteryStatus?) -> Void) {
        callback = onChange
        let context = Unmanaged.passUnretained(self).toOpaque()
        source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            let monitor = Unmanaged<PowerMonitor>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { monitor.refresh() }
        }, context)?.takeRetainedValue()
        if let source { CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes) }
        refresh()
    }

    func stop() {
        if let source { CFRunLoopSourceInvalidate(source) }
        source = nil
        callback = nil
    }

    private func refresh() {
        callback?(readBattery())
    }

    private func readBattery() -> BatteryStatus? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [AnyObject] else { return nil }
        for source in list {
            guard let values = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  values[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let capacity = values[kIOPSCurrentCapacityKey] as? Int,
                  let maxCapacity = values[kIOPSMaxCapacityKey] as? Int, maxCapacity > 0 else { continue }
            let charging = values[kIOPSIsChargingKey] as? Bool ?? false
            let pluggedIn = values[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue
            return BatteryStatus(
                fraction: min(1, max(0, Double(capacity) / Double(maxCapacity))),
                charging: charging, pluggedIn: pluggedIn,
                minutes: values[charging ? kIOPSTimeToFullChargeKey : kIOPSTimeToEmptyKey] as? Int
            )
        }
        return nil
    }
}
