import Foundation

/// 母艦の見る口（iot/view.py）が返す形。キーは snake_case のまま届く（デコーダで変換）
struct EnvPayload: Codable, Equatable {
    var now: String
    var staleMinutes: Int
    var comfort: [Double]
    var aircon: String
    var latest: Latest?
    var low: Mark?
    var high: Mark?
    var series: [[Double]]
    var cameras: [CameraInfo]?
    var setpoint: Int?            // 暖房の設定温度（本人が選んだもの。無ければ cages.toml）
    var setpointRange: [Int]?     // 選べる幅（つける温度〜止める温度）

    var setpointBounds: ClosedRange<Int> {
        let r = setpointRange ?? [20, 26]
        return (r.first ?? 20)...(r.last ?? 26)
    }

    struct Latest: Codable, Equatable {
        var temp: Double
        var humid: Double?
        var ageMin: Int
    }

    struct Mark: Codable, Equatable {
        var temp: Double
        var at: String
    }

    var comfortLow: Double { comfort.first ?? 20 }
    var comfortHigh: Double { comfort.last ?? 26 }

    /// グラフの点（時刻・温度）
    var points: [TempPoint] {
        series.compactMap { $0.count == 2 ? TempPoint(at: Date(timeIntervalSince1970: $0[0]), temp: $0[1]) : nil }
    }
}

struct TempPoint: Identifiable, Equatable {
    var at: Date
    var temp: Double
    var id: Date { at }
}

struct CameraInfo: Codable, Equatable, Identifiable, Hashable {
    var id: Int
    var label: String
    var live: Bool
    var error: String
}

struct Animal: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var species: String
    var recent: [LogEntry]

    var kind: Species { Species(rawValue: id) ?? .bearded }

    /// いちばん新しいごはんの日
    var lastFeed: LogEntry? { recent.first { $0.kind == "feed" } }
}

struct LogEntry: Codable, Equatable, Hashable {
    var date: String
    var kind: String
    var label: String
    var note: String
    var value: String
    var unit: String

    var day: Date? {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.date(from: date)
    }

    /// 「きょう」「きのう」「3日前」「12/2」
    var dayLabel: String {
        guard let d = day else { return date }
        let cal = Calendar.current
        let n = cal.dateComponents([.day], from: cal.startOfDay(for: d), to: cal.startOfDay(for: .now)).day ?? 0
        switch n {
        case 0: return "きょう"
        case 1: return "きのう"
        case 2...6: return "\(n)日前"
        default: return d.formatted(.dateTime.month(.defaultDigits).day())
        }
    }
}

struct AirconReply: Codable {
    var ok: Bool
    var message: String
    var aircon: String
    var setpoint: Int?
}

struct AirconRequest: Codable {
    var cmd: String
    var setpoint: Int?
}

/// いまの様子。見出しと子たちの顔はここから決まる
enum Status: Equatable {
    case loading
    case ok
    case cold
    case hot
    case stale(minutes: Int)
    case noData
    case unreachable
    case noServer

    var headline: String {
        switch self {
        case .loading: "のぞいています…"
        case .ok: DayPart() == .night ? "みんな すやすや" : "みんな ぬくぬく"
        case .cold: "ちょっと さむいかも"
        case .hot: "ちょっと あついかも"
        case .stale: "温度が とどいていない"
        case .noData: "温度が まだ ない"
        case .unreachable: "Mac に とどかない"
        case .noServer: "Mac の住所を 入れてね"
        }
    }

    var mood: Mood {
        switch self {
        case .ok: DayPart() == .night ? .sleepy : .comfy
        case .cold: .cold
        case .hot: .hot
        case .loading: .comfy
        default: .unknown
        }
    }

    /// 数字を薄くするとき（古い値・届かないときの控え）
    var dimmed: Bool {
        switch self {
        case .stale, .unreachable: true
        default: false
        }
    }
}
