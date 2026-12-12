import AVFoundation

/// 効果音。音は tools/make-sfx.py がゼロから合成した WAV（Resources/Sound/<rawValue>.wav）。
///
///     Sfx.play(.tap)
///     Sfx.play(.star, pitch: 1.12)   // 続けて鳴らすたびに上げる、など
///
/// - セッションは `.ambient`：消音スイッチに従い、本人が聞いている音楽と混ざる。マイクには一切触れない（録音しない）
/// - オン／オフは UserDefaults の "sound.on"（未設定なら オン）。設定画面は `@AppStorage("sound.on")` で同じ値を持てる
/// - 音ごとに小さな再生器の束を一度だけ作っておき、連打しても重ねて鳴らせる（束が尽きたら、いちばん古いものを使い回す）
/// - pitch は本当に音程が変わる（テープの早回しと同じで、高いほど少し短い）。
///   AVAudioPlayer の rate は音程を保ったまま速さだけを変えるので使わず、AVAudioEngine の再生ノードに
///   音程をずらした波形を渡している
enum Sfx: String, CaseIterable {
    case tap, feed, poop, loose, refuse, swipe, open, close, tab, undo, star, celebrate, fanfare, alert, away, home

    static let defaultsKey = "sound.on"

    /// 全体のオン／オフ。未設定なら オン
    static var isOn: Bool {
        get { UserDefaults.standard.object(forKey: defaultsKey) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: defaultsKey) }
    }

    /// 鳴らす。pitch は 1 が元の高さ（0.5〜2 に収める）。tap と swipe は毎回わずかに揺らす（0.94〜1.06）
    static func play(_ s: Sfx, pitch: Float = 1) {
        guard isOn else { return }
        var p = pitch
        if s == .tap || s == .swipe { p *= Float.random(in: 0.94...1.06) }
        SfxBank.shared.play(s, pitch: min(max(p, 0.5), 2))
    }

    /// 起動時に呼んでおくと、最初の1音が遅れない（呼ばなくても最初の play で用意する）
    static func preload() {
        guard isOn else { return }
        SfxBank.shared.prepare()
    }

    /// 同時に重ねられる数
    fileprivate var voices: Int {
        switch self {
        case .tap: return 4
        case .swipe: return 3
        case .celebrate, .fanfare: return 1
        default: return 2
        }
    }

    /// 音どうしの釣り合い。ファイルはどれもピーク −3 dBFS なので、何度も鳴る小さな音ほど下げる
    fileprivate var level: Float {
        switch self {
        case .tap, .swipe: return 0.45
        case .tab, .close: return 0.5
        case .open: return 0.55
        case .undo, .refuse: return 0.6
        case .loose, .alert, .away, .home: return 0.7
        case .feed, .poop, .star: return 0.75
        case .celebrate: return 0.85
        case .fanfare: return 1
        }
    }
}

private final class SfxBank: @unchecked Sendable {
    static let shared = SfxBank()

    private let lock = NSLock()
    private let engine = AVAudioEngine()
    private var clips: [Sfx: AVAudioPCMBuffer] = [:]
    private var pools: [Sfx: [AVAudioPlayerNode]] = [:]
    private var cursor: [Sfx: Int] = [:]
    private var prepared = false
    private var stale = false   // 電話などで止められた。次に鳴らすとき起こし直す

    private init() {
        let center = NotificationCenter.default
        center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: nil) { [weak self] _ in
            self?.markStale()
        }
        center.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil) { [weak self] _ in
            self?.markStale()
        }
    }

    func prepare() {
        lock.lock(); defer { lock.unlock() }
        prepareLocked()
        _ = startLocked()
    }

    func play(_ s: Sfx, pitch: Float) {
        lock.lock(); defer { lock.unlock() }
        prepareLocked()
        guard let clip = clips[s], let pool = pools[s], !pool.isEmpty, startLocked() else { return }
        let i = cursor[s, default: 0]
        cursor[s] = (i + 1) % pool.count
        let node = pool[i]
        let buffer = abs(pitch - 1) < 0.001 ? clip : (Self.repitch(clip, by: pitch) ?? clip)
        node.stop()
        node.volume = s.level
        node.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        node.play()
    }

    private func markStale() {
        lock.lock(); defer { lock.unlock() }
        stale = true
    }

    /// 一度だけ: セッションを .ambient にし、全部の音を読み込み、音ごとの再生器の束を繋ぐ
    private func prepareLocked() {
        guard !prepared else { return }
        prepared = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [])
        for s in Sfx.allCases {
            guard let url = Self.url(for: s),
                  let file = try? AVAudioFile(forReading: url),
                  let clip = AVAudioPCMBuffer(pcmFormat: file.processingFormat,
                                              frameCapacity: AVAudioFrameCount(file.length)),
                  (try? file.read(into: clip)) != nil else { continue }
            clips[s] = clip
            pools[s] = (0..<s.voices).map { _ in
                let node = AVAudioPlayerNode()
                engine.attach(node)
                engine.connect(node, to: engine.mainMixerNode, format: clip.format)
                return node
            }
        }
        engine.prepare()
    }

    private func startLocked() -> Bool {
        if stale {
            stale = false
            engine.stop()
        }
        if engine.isRunning { return true }
        do {
            try AVAudioSession.sharedInstance().setActive(true)
            try engine.start()
            return true
        } catch {
            return false
        }
    }

    private static func url(for s: Sfx) -> URL? {
        Bundle.main.url(forResource: s.rawValue, withExtension: "wav")
            ?? Bundle.main.url(forResource: s.rawValue, withExtension: "wav", subdirectory: "Sound")
    }

    /// 音程をずらした波形（線形補間で読み飛ばす＝テープの早回し）。rate 1.06 で 1.06 倍高く、1/1.06 の長さ
    private static func repitch(_ src: AVAudioPCMBuffer, by rate: Float) -> AVAudioPCMBuffer? {
        let n = Int(src.frameLength)
        let r = Double(rate)
        let m = Int(Double(n - 1) / r) + 1
        guard n > 1, let input = src.floatChannelData?[0],
              let dst = AVAudioPCMBuffer(pcmFormat: src.format, frameCapacity: AVAudioFrameCount(m)),
              let output = dst.floatChannelData?[0] else { return nil }
        for j in 0..<m {
            let x = Double(j) * r
            let k = min(Int(x), n - 1)
            let f = Float(x - Double(k))
            let a = input[k]
            let b = k + 1 < n ? input[k + 1] : 0
            output[j] = a + (b - a) * f
        }
        dst.frameLength = AVAudioFrameCount(m)
        return dst
    }
}
