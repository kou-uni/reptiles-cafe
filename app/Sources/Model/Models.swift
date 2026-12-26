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
    var humidSeries: [[Double]]?  // [時刻, 湿度]（series は昔のアプリのため [時刻, 温度] のまま）
    var humidLow: Mark?
    var humidHigh: Mark?
    var days: [String]?           // 記録がある日（古い順）
    var events: [AirconEvent]?    // 送った命令（直近7日、新しい順）
    var light: LightInfo?         // 部屋の照明（夜に様子を見るあいだだけ）
    var source: String?           // 温度計の名前（2026-12-26 から SwitchBot ハブ2。古い母艦は送らない）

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
    var points: [TempPoint] { TempPoint.from(series) }
    var humidPoints: [TempPoint] { TempPoint.from(humidSeries ?? []) }
}

/// 部屋の照明。つけたら決まった分数で母艦が自動で消す。赤外線なので「送った命令」しか分からない
struct LightInfo: Codable, Equatable {
    var ready: Bool               // 照明の ID が Mac に置いてあるか
    var on: Bool
    var since: Double?
    var by: String?
    var offAt: Double?
    var autoOffMinutes: Int

    var offDate: Date? { offAt.map { Date(timeIntervalSince1970: $0) } }
}

struct LightReply: Codable {
    var ok: Bool
    var message: String
    var light: LightInfo
}

/// 過去の1日（/day/2026-12-11.json）
struct DayPayload: Codable, Equatable {
    var date: String
    var comfort: [Double]
    var series: [[Double]]
    var humidSeries: [[Double]]
    var low: EnvPayload.Mark?
    var high: EnvPayload.Mark?
    var humidLow: EnvPayload.Mark?
    var humidHigh: EnvPayload.Mark?
    var events: [AirconEvent]
}

/// 母艦が送ったエアコンの命令。リモコンで直接いじった分は、ここには無い（赤外線は一方通行）
struct AirconEvent: Codable, Equatable, Identifiable, Hashable {
    var t: Double
    var cmd: String               // heat / off
    var by: String                // auto（母艦の自動）/ app（このアプリ）/ hand（Slack・端末）
    var temp: Double?
    var setpoint: Int?
    var resend: Bool?
    var dryRun: Bool?

    var id: String { "\(Int(t))-\(cmd)" }
    var at: Date { Date(timeIntervalSince1970: t) }
    var isHeat: Bool { cmd == "heat" }
    var isAuto: Bool { by == "auto" }

    var what: String {
        if isHeat { return resend == true ? "暖房を送り直した" : "暖房 \(setpoint.map { "\($0)℃" } ?? "") をつけた" }
        return "暖房を止めた"
    }

    /// 記録の行に入る短い形
    var short: String {
        if isHeat { return resend == true ? "暖房を送り直し" : "暖房 \(setpoint.map { "\($0)℃" } ?? "")" }
        return "止めた"
    }

    var who: String {
        switch by {
        case "auto": "自動"
        case "app": "アプリ"
        default: "Slack・端末"
        }
    }
}

struct TempPoint: Identifiable, Equatable {
    var at: Date
    var temp: Double              // 湿度の線のときは湿度
    var id: Date { at }

    static func from(_ rows: [[Double]]) -> [TempPoint] {
        rows.compactMap { $0.count == 2 ? TempPoint(at: Date(timeIntervalSince1970: $0[0]), temp: $0[1]) : nil }
    }
}

struct CameraInfo: Codable, Equatable, Identifiable, Hashable {
    var id: Int
    var label: String
    var live: Bool
    var error: String
    /// 寄った所を、母艦が元の細かさで切り出せるカメラか（Tapo）。古い母艦は送ってこない
    var sharp: Bool? = nil
    /// 背景を差し替えられるカメラか（cages.toml に scene がある＝Tapo）。バーチャルケージを選べる
    var scene: Bool? = nil
}

struct Animal: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var species: String
    var recent: [LogEntry]
    var history: [LogEntry]? = nil   // 新しい順に12件（古い Mac の口には無い）
    var streak: Int? = nil           // ふつうのフンが何回続いているか

    var kind: Species { Species(rawValue: id) ?? .bearded }
    var entries: [LogEntry] { history ?? recent }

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

/// ワンタップ記録の返事
struct LogReply: Codable {
    var ok: Bool
    var message: String
    var line: String?
    var animal: Animal?
    var celebrate: Bool?
}

/// Hub の赤外線リモコン（照明を選んでもらう）
struct Remote: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var type: String
    var looksLikeLight: Bool { type.lowercased().contains("light") }
}

struct RemotesReply: Codable {
    var ok: Bool
    var message: String?
    var remotes: [Remote]
    var current: String?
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
        case .ok: DayPart() == .night ? "夜も ぬくぬく" : "みんな ぬくぬく"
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

    /// その子の顔。ちょうどいいときは、その子の昼夜で決める
    /// （フトアゴは昼に起きて夜に眠る。レオパとクレスは夜に起きて、昼はうとうと）
    func mood(for sp: Species, part: DayPart = DayPart()) -> Mood {
        guard self == .ok else { return mood }
        let nocturnal = sp != .bearded
        switch part {
        case .night: return nocturnal ? .comfy : .sleepy
        case .day: return nocturnal ? .sleepy : .comfy
        default: return .comfy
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
