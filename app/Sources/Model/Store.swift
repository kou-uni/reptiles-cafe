import Foundation
import Observation

/// 母艦との話。60秒ごとに読み直す。届かないときは最後に見えた値を「控え」として出す（壊れて見せない）
@Observable @MainActor
final class Store {
    var env: EnvPayload?
    var animals: [Animal] = []
    var lastSeen: Date?          // 最後に母艦から読めた時刻
    var failing = false
    var sending = false
    var toast: String?
    var server: String {
        didSet { UserDefaults.standard.set(server, forKey: Keys.server) }
    }
    /// 留守番モード（家を空けているあいだ、開いた一瞬で「家は大丈夫」を出す）
    var away: Bool {
        didSet { UserDefaults.standard.set(away, forKey: Keys.away) }
    }

    let demo: Bool
    private let session: URLSession

    private enum Keys {
        static let server = "serverURL", env = "cache.env", animals = "cache.animals", seen = "cache.seen", away = "away"
    }

    init() {
        let args = ProcessInfo.processInfo.arguments
        demo = args.contains("-demo")
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 8
        cfg.waitsForConnectivity = false
        session = URLSession(configuration: cfg)
        let planted = (Bundle.main.object(forInfoDictionaryKey: "RCServerURL") as? String) ?? ""
        server = UserDefaults.standard.string(forKey: Keys.server) ?? planted
        away = UserDefaults.standard.bool(forKey: Keys.away) || args.contains("-away")
        if demo {
            env = Demo.env(cold: args.contains("-cold"))
            animals = Demo.animals
            lastSeen = .now
            if args.contains("-offline") { failing = true; lastSeen = .now.addingTimeInterval(-38 * 60) }
        } else {
            loadCache()
        }
    }

    var baseURL: URL? {
        let s = server.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty, let u = URL(string: s.hasPrefix("http") ? s : "http://\(s)"), u.host != nil else { return nil }
        return u
    }

    func camURL(_ id: Int) -> URL? { baseURL?.appending(path: "cam/\(id).mjpg") }
    /// ケージの代わりの全面ページ（母艦の /live）。大きな画面のブラウザで開く。番号なし＝Tapo
    var livePageURL: URL? { baseURL?.appending(path: "live") }
    /// アプリの中で映すバーチャルケージ。lite は間引いた軽い映像（小さな窓とモバイル回線）
    /// whole は全体を入れる（iPhone の横は 16:9 より細長いので、上の太陽が切れないように）
    func liveURL(_ id: Int, lite: Bool, whole: Bool = false) -> URL? {
        var q = [URLQueryItem(name: "app", value: "1")]
        if lite { q.append(URLQueryItem(name: "lite", value: "1")) }
        if whole { q.append(URLQueryItem(name: "fit", value: "contain")) }
        return baseURL?.appending(path: "live/\(id)").appending(queryItems: q)
    }

    /// 過去の1日。きょう以外は変わらないので覚えておく
    private var dayCache: [String: DayPayload] = [:]

    func day(_ date: String) async -> DayPayload? {
        if let d = dayCache[date] { return d }
        if demo { return Demo.day(date) }
        guard let base = baseURL, let d: DayPayload = try? await get(base.appending(path: "day/\(date).json")) else { return nil }
        if date != days.last { dayCache[date] = d }
        return d
    }

    /// 記録がある日（古い順）。きょうを含む
    var days: [String] { env?.days ?? [] }

    var status: Status {
        if !demo && baseURL == nil { return .noServer }
        if failing { return .unreachable }
        guard let env else { return .loading }
        guard let l = env.latest else { return .noData }
        if l.ageMin > env.staleMinutes { return .stale(minutes: l.ageMin) }
        if l.temp < env.comfortLow { return .cold }
        if l.temp > env.comfortHigh { return .hot }
        return .ok
    }

    var cameras: [CameraInfo] { env?.cameras ?? [] }

    // MARK: 読む

    func refresh() async {
        guard !demo, let base = baseURL else { return }
        do {
            async let e: EnvPayload = get(base.appending(path: "env.json"))
            async let a: [Animal] = get(base.appending(path: "animals.json"))
            let (newEnv, newAnimals) = try await (e, a)
            env = newEnv
            animals = newAnimals
            lastSeen = .now
            failing = false
            saveCache()
        } catch {
            failing = true
        }
    }

    private func get<T: Decodable>(_ url: URL) async throws -> T {
        let (data, resp) = try await session.data(from: url)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try Self.decoder.decode(T.self, from: data)
    }

    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return d
    }()

    // MARK: エアコン

    /// heat / off を送る。判断（26℃超なら暖房は断る など）は母艦の aircon.py が持つ
    func aircon(_ cmd: String, setpoint: Int? = nil) async {
        sending = true
        defer { sending = false }
        if demo {
            try? await Task.sleep(for: .milliseconds(700))
            if let setpoint { env?.setpoint = setpoint }
            show(cmd == "heat" ? "暖房 \(setpoint ?? 22)℃ を送りました" : "止める命令を送りました")
            return
        }
        guard let base = baseURL else { return }
        var req = URLRequest(url: base.appending(path: "aircon"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONEncoder().encode(AirconRequest(cmd: cmd, setpoint: cmd == "heat" ? setpoint : nil))
        req.timeoutInterval = 20
        do {
            let (data, _) = try await session.data(for: req)
            let r = try Self.decoder.decode(AirconReply.self, from: data)
            env?.aircon = r.aircon
            if let sp = r.setpoint { env?.setpoint = sp }
            show(r.message.isEmpty ? (r.ok ? "送りました" : "送れませんでした") : r.message)
            await refresh()   // 記録（いつ・誰が）を読み直す
        } catch {
            show("Mac に とどきませんでした")
        }
    }

    // MARK: 照明

    /// on / off を送る。つけたら母艦が auto_off_minutes 分で自動で消す
    func light(_ cmd: String) async {
        sending = true
        defer { sending = false }
        if demo {
            try? await Task.sleep(for: .milliseconds(600))
            let m = env?.light?.autoOffMinutes ?? 10
            env?.light?.on = cmd == "on"
            env?.light?.offAt = cmd == "on" ? Date.now.addingTimeInterval(Double(m) * 60).timeIntervalSince1970 : nil
            show(cmd == "on" ? "照明をつけました。\(m)分で自動で消えます" : "照明を消しました")
            return
        }
        guard let base = baseURL else { return }
        var req = URLRequest(url: base.appending(path: "light"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONEncoder().encode(["cmd": cmd])
        req.timeoutInterval = 20
        do {
            let (data, _) = try await session.data(for: req)
            let r = try Self.decoder.decode(LightReply.self, from: data)
            env?.light = r.light
            show(r.message)
        } catch {
            show("Mac に とどきませんでした")
        }
    }

    // MARK: ワンタップ記録

    /// feed / poop / refuse を1行。返ってきたその子の様子で置き換える。届かなければ nil
    func log(_ a: Animal, kind: String, loose: Bool = false) async -> LogReply? {
        if demo { return demoLog(a, kind: kind, loose: loose) }
        guard let base = baseURL else { return nil }
        return await post(base.appending(path: "log"), ["animal": a.id, "kind": kind, "loose": loose])
    }

    func undo(_ a: Animal, line: String) async {
        if demo {
            if let i = animals.firstIndex(where: { $0.id == a.id }), var h = animals[i].history, !h.isEmpty {
                h.removeFirst()
                animals[i].history = h
                animals[i].recent = Array(h.prefix(3))
                animals[i].streak = Self.streak(h)
            }
            show("取り消しました")
            return
        }
        guard let base = baseURL else { return }
        let r: LogReply? = await post(base.appending(path: "log/undo"), ["animal": a.id, "line": line])
        show(r?.message ?? "Mac に とどきませんでした")
    }

    private func post(_ url: URL, _ body: [String: Any]) async -> LogReply? {
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        req.timeoutInterval = 12
        guard let (data, _) = try? await session.data(for: req),
              let r = try? Self.decoder.decode(LogReply.self, from: data) else { return nil }
        if let a = r.animal, let i = animals.firstIndex(where: { $0.id == a.id }) {
            animals[i] = a
            saveCache()
        }
        return r
    }

    /// 見本のときは手元だけで数える（Mac の is_loose / celebrates と同じ決まり）
    private func demoLog(_ a: Animal, kind: String, loose: Bool) -> LogReply? {
        guard let i = animals.firstIndex(where: { $0.id == a.id }) else { return nil }
        let note = kind == "feed" ? "（アプリ）" : kind == "refuse" ? "食べなかった（アプリ）" : loose ? "ゆるい（アプリ）" : "ふつう（アプリ）"
        let label = kind == "feed" ? "ごはん" : kind == "refuse" ? "食べなかった" : "フン"
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        let e = LogEntry(date: f.string(from: .now), kind: kind, label: label, note: note, value: "", unit: "")
        var h = animals[i].entries
        h.insert(e, at: 0)
        animals[i].history = Array(h.prefix(12))
        animals[i].recent = Array(h.prefix(3))
        animals[i].streak = kind == "poop" ? (loose ? 0 : (animals[i].streak ?? 0) + 1) : animals[i].streak
        let n = animals[i].streak ?? 0
        return LogReply(ok: true, message: "記録しました", line: "\(e.date),\(kind),,,\(note)", animal: animals[i],
                        celebrate: kind == "poop" && !loose && Self.celebrates(n))
    }

    static func celebrates(_ n: Int) -> Bool { [3, 5, 7].contains(n) || (n >= 10 && n % 10 == 0) }

    static func streak(_ h: [LogEntry]) -> Int {
        var n = 0
        for e in h where e.kind == "poop" {
            if e.note.contains("ゆるい") || (e.note.hasPrefix("下痢") && !e.note.contains("ではな")) { break }
            n += 1
        }
        return n
    }

    // MARK: 照明を選ぶ

    func remotes() async -> RemotesReply? {
        if demo {
            try? await Task.sleep(for: .milliseconds(500))
            return RemotesReply(ok: true, remotes: [.init(id: "demo-1", name: "部屋の照明", type: "Light"),
                                                    .init(id: "demo-2", name: "エアコン", type: "Air Conditioner")],
                                current: nil)
        }
        guard let base = baseURL else { return nil }
        return try? await get(base.appending(path: "light/remotes"))
    }

    func registerLight(_ id: String) async {
        if demo {
            env?.light?.ready = true
            show("照明を登録しました")
            return
        }
        guard let base = baseURL else { return }
        var req = URLRequest(url: base.appending(path: "light/register"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONEncoder().encode(["id": id])
        do {
            let (data, _) = try await session.data(for: req)
            let r = try Self.decoder.decode(LightReply.self, from: data)
            env?.light = r.light
            show(r.message)
        } catch {
            show("Mac に とどきませんでした")
        }
    }

    func show(_ message: String) {
        toast = message
        Task {
            try? await Task.sleep(for: .seconds(4))
            if toast == message { toast = nil }
        }
    }

    // MARK: 控え

    private func saveCache() {
        let enc = JSONEncoder()
        enc.keyEncodingStrategy = .convertToSnakeCase
        UserDefaults.standard.set(try? enc.encode(env), forKey: Keys.env)
        UserDefaults.standard.set(try? enc.encode(animals), forKey: Keys.animals)
        UserDefaults.standard.set(lastSeen, forKey: Keys.seen)
    }

    private func loadCache() {
        let ud = UserDefaults.standard
        if let d = ud.data(forKey: Keys.env) { env = try? Self.decoder.decode(EnvPayload.self, from: d) }
        if let d = ud.data(forKey: Keys.animals) { animals = (try? Self.decoder.decode([Animal].self, from: d)) ?? [] }
        lastSeen = ud.object(forKey: Keys.seen) as? Date
    }
}
