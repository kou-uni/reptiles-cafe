import Foundation

/// 見本の値（起動引数 -demo）。画面の確認とスクリーンショット用。カメラは絵で代わりに出す
enum Demo {
    /// 10分ごとの温度と湿度。end から24時間ぶん
    private static func lines(until end: Date, seed: Double = 0) -> ([[Double]], [[Double]]) {
        var temp: [[Double]] = [], humid: [[Double]] = []
        for i in stride(from: 24 * 6, through: 0, by: -1) {
            let t = end.addingTimeInterval(Double(-i) * 600)
            let h = Double(Calendar.current.component(.hour, from: t)) + Double(Calendar.current.component(.minute, from: t)) / 60
            let c = 24.2 + 1.3 * sin((h - 9) / 24 * 2 * .pi) + 0.06 * sin(Double(i) * 0.35 + seed) - seed * 0.3
            let w = 52 - 4 * sin((h - 9) / 24 * 2 * .pi) + 0.8 * sin(Double(i) * 0.2 + seed)
            temp.append([t.timeIntervalSince1970, (c * 100).rounded() / 100])
            humid.append([t.timeIntervalSince1970, (w * 10).rounded() / 10])
        }
        return (temp, humid)
    }

    private static func ev(_ back: TimeInterval, _ cmd: String, _ by: String, _ sp: Int? = nil) -> AirconEvent {
        .init(t: Date.now.addingTimeInterval(-back).timeIntervalSince1970, cmd: cmd, by: by, temp: 20, setpoint: sp)
    }

    static func env(cold: Bool = false) -> EnvPayload {
        let now = Date.now
        let (series, humid) = lines(until: now)
        let temp = cold ? 19.4 : series.last![1]
        return EnvPayload(
            now: ISO8601DateFormatter().string(from: now), staleMinutes: 15, comfort: [20, 26],
            aircon: cold ? "暖房 22℃ の命令を送った（12/12 06:40）" : "こちらからは命令を送っていない",
            latest: .init(temp: temp, humid: 52, ageMin: 1),
            low: .init(temp: 22.9, at: "05:50"), high: .init(temp: 25.5, at: "14:10"),
            series: series,
            cameras: [.init(id: 0, label: "カメラ 1", live: false, error: ""),
                      .init(id: 1, label: "スタックチャン", live: false, error: "")],
            setpoint: 22, setpointRange: [20, 26],
            humidSeries: humid, humidLow: .init(temp: 47.9, at: "14:20"), humidHigh: .init(temp: 56.3, at: "03:10"),
            days: (0...3).reversed().map(today),
            events: [ev(2 * 3600, "off", "app"), ev(7 * 3600, "heat", "auto", 22), ev(30 * 3600, "off", "auto"),
                     ev(36 * 3600, "heat", "hand", 23)],
            light: .init(ready: true, on: ProcessInfo.processInfo.arguments.contains("-lighton"), since: nil, by: "app",
                         offAt: ProcessInfo.processInfo.arguments.contains("-lighton") ? now.addingTimeInterval(7 * 60 + 20).timeIntervalSince1970 : nil,
                         autoOffMinutes: 10),
            source: "SwitchBot ハブ2")
    }

    static func day(_ date: String) -> DayPayload {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        let start = f.date(from: date) ?? .now
        let end = min(start.addingTimeInterval(86400 - 600), .now)
        let seed = Double(date.suffix(2)) ?? 0
        let (series, humid) = lines(until: end, seed: seed.truncatingRemainder(dividingBy: 3))
        let events = env().events?.filter { $0.at >= start && $0.at < start.addingTimeInterval(86400) } ?? []
        return DayPayload(date: date, comfort: [20, 26], series: series, humidSeries: humid,
                          low: .init(temp: 21.8, at: "06:10"), high: .init(temp: 25.1, at: "15:00"),
                          humidLow: .init(temp: 47.0, at: "15:20"), humidHigh: .init(temp: 57.2, at: "05:40"),
                          events: events)
    }

    static let animals: [Animal] = [
        Animal(id: "bearded", name: "とろび", species: "フトアゴヒゲトカゲ", recent: [
            .init(date: today(0), kind: "poop", label: "フン", note: "朝の食事のあと。いい感じ", value: "", unit: ""),
            .init(date: today(0), kind: "feed", label: "ごはん", note: "小松菜7割・人工フード3割くらい", value: "", unit: ""),
            .init(date: today(2), kind: "poop", label: "フン", note: "ふつう", value: "", unit: ""),
        ], streak: 4),
        Animal(id: "crested", name: "おぼろ", species: "クレステッドゲッコー", recent: [
            .init(date: today(1), kind: "feed", label: "ごはん", note: "人工フード", value: "", unit: ""),
        ]),
        Animal(id: "leopard", name: "かすれ", species: "レオパードゲッコー", recent: [
            .init(date: today(3), kind: "feed", label: "ごはん", note: "コオロギ3匹", value: "", unit: ""),
            .init(date: today(6), kind: "shed", label: "脱皮", note: "きれいに脱げた", value: "", unit: ""),
        ]),
    ]

    private static func today(_ back: Int) -> String {
        let d = Calendar.current.date(byAdding: .day, value: -back, to: .now)!
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f.string(from: d)
    }
}
