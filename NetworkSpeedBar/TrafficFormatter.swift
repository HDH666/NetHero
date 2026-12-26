import Foundation

struct RateText: Equatable {
    let number: String
    let unit: String
    var label: String { number + unit }
}

enum TrafficFormatter {
    static func formatBytes(_ bytes: UInt64) -> String {
        switch bytes {
        case 0..<1_024:
            return "\(bytes) B"
        case 1_024..<1_048_576:
            return String(format: "%.1f KB", Double(bytes) / 1_024)
        case 1_048_576..<1_073_741_824:
            return String(format: "%.2f MB", Double(bytes) / 1_048_576)
        default:
            return String(format: "%.2f GB", Double(bytes) / 1_073_741_824)
        }
    }

    // Use four characters at most, with one decimal below ten units.
    static func formatSpeed(_ bytes: UInt64?) -> RateText {
        guard let bytes else { return RateText(number: "–", unit: "") }
        var value = Double(bytes)
        var suffix = "B"
        for unit in ["K", "M", "G", "T", "P", "E"] {
            if value < 999.5 { break }
            value /= 1024
            suffix = unit
        }
        if value < 9.95 && suffix != "B" {
            let tenths = Int((value * 10).rounded())
            return RateText(number: "\(tenths / 10).\(tenths % 10)", unit: suffix)
        }
        return RateText(number: String(Int(value.rounded())), unit: suffix)
    }
}
