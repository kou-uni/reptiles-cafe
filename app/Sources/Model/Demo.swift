import Foundation

/// 見本の値（起動引数 -demo）。画面の確認とスクリーンショット用。カメラは絵で代わりに出す
enum Demo {
    static func env(cold: Bool = false) -> EnvPayload {
        let now = Date.now
        var series: [[Double]] = []
        for i in stride(from: 24 * 6, through: 0, by: -1) {   // 10分ごと24時間
            let t = now.addingTimeInterval(Double(-i) * 600)
            let h = Double(Calendar.current.component(.hour, from: t)) + Double(Calendar.current.component(.minute, from: t)) / 60
            let base = 24.2 + 1.3 * sin((h - 9) / 24 * 2 * .pi) + 0.06 * sin(Double(i) * 0.35)
            series.append([t.timeIntervalSince1970, (base * 100).rounded() / 100])
        }
        let temp = cold ? 19.4 : series.last![1]
        return EnvPayload(
            now: ISO8601DateFormatter().string(from: now), staleMinutes: 15, comfort: [20, 26],
            aircon: cold ? "暖房 22℃ の命令を送った（12/12 06:40）" : "こちらからは命令を送っていない",
            latest: .init(temp: temp, humid: 52, ageMin: 1),
            low: .init(temp: 22.9, at: "05:50"), high: .init(temp: 25.5, at: "14:10"),
            series: series,
            cameras: [.init(id: 0, label: "カメラ 1", live: false, error: ""),
                      .init(id: 1, label: "カメラ 2", live: false, error: "")],
            setpoint: 22, setpointRange: [20, 26])
    }

    static let animals: [Animal] = [
        Animal(id: "bearded", name: "とろび", species: "フトアゴヒゲトカゲ", recent: [
            .init(date: today(0), kind: "poop", label: "フン", note: "朝の食事のあと。いい感じ", value: "", unit: ""),
            .init(date: today(0), kind: "feed", label: "ごはん", note: "小松菜7割・人工フード3割くらい", value: "", unit: ""),
            .init(date: today(2), kind: "poop", label: "フン", note: "ふつう", value: "", unit: ""),
        ]),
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
