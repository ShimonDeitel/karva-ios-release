import Foundation

/// Resolved unit preference. Stored setting is "automatic" | "miles" | "kilometers".
struct Units: Equatable {
    var usesMiles: Bool

    static let settingKey = "unitsSetting"

    static func current() -> Units {
        switch UserDefaults.standard.string(forKey: settingKey) ?? "automatic" {
        case "miles": return Units(usesMiles: true)
        case "kilometers": return Units(usesMiles: false)
        default: return Units(usesMiles: Locale.current.measurementSystem == .us)
        }
    }

    var distanceUnit: String { usesMiles ? "mi" : "km" }
    var speedUnit: String { usesMiles ? "mph" : "km/h" }

    func distanceValue(_ meters: Double) -> Double {
        usesMiles ? meters / 1609.344 : meters / 1000
    }

    func distanceString(_ meters: Double) -> String {
        let v = distanceValue(meters)
        return v >= 100 ? String(format: "%.0f", v) : String(format: "%.1f", v)
    }

    func speedValue(_ mps: Double) -> Double {
        usesMiles ? mps * 2.236936 : mps * 3.6
    }

    func speedString(_ mps: Double) -> String {
        String(format: "%.0f", speedValue(mps))
    }
}

enum Format {
    /// 1:23:45 for hours, 23:45 under an hour.
    static func duration(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.rounded()))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%d:%02d", m, s)
    }

    static func dateLine(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .shortened)
    }

    static func defaultTitle(for date: Date, calendar: Calendar = .current) -> String {
        let hour = calendar.component(.hour, from: date)
        switch hour {
        case 5..<11: return "Morning Drive"
        case 11..<14: return "Midday Drive"
        case 14..<18: return "Afternoon Drive"
        case 18..<22: return "Evening Drive"
        default: return "Night Drive"
        }
    }
}
