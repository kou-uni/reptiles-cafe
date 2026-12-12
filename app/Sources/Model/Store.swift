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

    let demo: Bool
    private let session: URLSession

    private enum Keys {
        static let server = "serverURL", env = "cache.env", animals = "cache.animals", seen = "cache.seen"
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
