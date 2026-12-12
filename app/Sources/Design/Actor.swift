import AVFoundation
import SwiftUI

/// 役者の動き。動画は actor-<種>-<動き>.mov（緑を抜いた透明つき HEVC。tools/key-actor.sh で作る）
/// ループ（idle・sleep・cold・hot）はずっと流す。ほかは1回だけ流して、終わったらループへ戻る。
/// どの動画も「ホームポーズで始まり、ホームポーズで終わる」約束（grok-pack-5）なので、つなぎ目なしで渡せる
enum Act: String, CaseIterable {
    case idle, tap, feed, relief, cheer, sleep, cold, hot

    var loops: Bool { [.idle, .sleep, .cold, .hot].contains(self) }

    /// 温度と時間の顔から、流しておくループ
    static func loop(for mood: Mood) -> Act {
        switch mood {
        case .sleepy: .sleep
        case .cold: .cold
        case .hot: .hot
        default: .idle
        }
    }

    /// 記録の反応から、1回だけの動き
    static func once(for reaction: Reaction?) -> Act? {
        switch reaction {
        case .eat: .feed
        case .relief: .relief
        case .cheer: .cheer
        case .none: nil
        default: .tap
        }
    }

    func url(_ sp: Species) -> URL? {
        Bundle.main.url(forResource: "actor-\(sp.rawValue)-\(rawValue)", withExtension: "mov")
    }
}

/// 1匹の役者。動画があれば透明つきで重ねて流し、無ければ fallback（止め絵）を出す。
/// ループの動画が無い動き（例：cold だけ未着）は idle で代わりにする
struct ActorView<Fallback: View>: View {
    var species: Species
    var loop: Act
    var action: Act?
    var trigger: Int
    @ViewBuilder var fallback: () -> Fallback
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let l = loop.url(species) != nil ? loop : .idle
        if !still, l.url(species) != nil {
            ActorPlayer(species: species, loop: l, action: action, trigger: trigger)
        } else {
            fallback()
        }
    }
}

extension Act {
    /// ホームポーズの止め絵（動画の最初のコマ）。動画が出るまでの下敷きと、動きを減らす設定のときの姿
    static func poster(_ sp: Species) -> UIImage? {
        Bundle.main.path(forResource: "actor-\(sp.rawValue)-home", ofType: "png").flatMap(UIImage.init(contentsOfFile:))
    }
}

/// 役者を「体の枠」で置く。外から見える大きさは体の幅×高さで、足もとが枠の下端。
/// 動画（正方形）は体の枠より大きいので、はみ出したまま重ねる。止め絵はホームポーズ
struct ActorFigure: View {
    var species: Species
    var loop: Act
    var action: Act? = nil
    var trigger: Int = 0
    var height: CGFloat

    var body: some View {
        let box = Act.box(species)
        let side = height / box.height
        Color.clear
            .frame(width: height * box.width / box.height, height: height)
            .overlay {
                ActorView(species: species, loop: loop, action: action, trigger: trigger) {
                    if let p = Act.poster(species) { Image(uiImage: p).resizable().scaledToFit() }
                }
                .frame(width: side, height: side)
                .offset(x: side * (0.5 - box.midX), y: side * (0.5 - box.midY))
                .allowsHitTesting(false)
            }
    }
}

private struct ActorPlayer: UIViewRepresentable {
    var species: Species
    var loop: Act
    var action: Act?
    var trigger: Int

    func makeUIView(context: Context) -> PlayerView {
        let v = PlayerView(poster: Act.poster(species))
        v.setLoop(loop.url(species))
        context.coordinator.last = (loop, trigger)
        return v
    }

    func updateUIView(_ v: PlayerView, context: Context) {
        let (lastLoop, lastTrigger) = context.coordinator.last
        context.coordinator.last = (loop, trigger)
        if trigger != lastTrigger, let a = action, let url = a.url(species) {
            v.playOnce(url, then: loop.url(species))
        } else if loop != lastLoop {
            v.setLoop(loop.url(species))
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }
    final class Coordinator { var last: (Act, Int) = (.idle, 0) }

    /// 1回だけの動きの後ろにループを並べておくので、終わりからループへ切れ目なく渡る。
    /// 新しい動画の最初のコマが出るまでは、ホームポーズの止め絵を見せる（どの動画もホームポーズで始まる）
    final class PlayerView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        private var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
        private let player = AVQueuePlayer()
        private var looper: AVPlayerLooper?
        private let poster = UIImageView()
        private var ready: NSKeyValueObservation?
        private var back: NSObjectProtocol?

        init(poster image: UIImage?) {
            super.init(frame: .zero)
            isOpaque = false
            backgroundColor = .clear
            isUserInteractionEnabled = false
            player.isMuted = true
            player.preventsDisplaySleepDuringVideoPlayback = false
            playerLayer.player = player
            playerLayer.videoGravity = .resizeAspect
            playerLayer.backgroundColor = UIColor.clear.cgColor
            poster.image = image
            poster.contentMode = .scaleAspectFit
            poster.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            addSubview(poster)
            ready = playerLayer.observe(\.isReadyForDisplay, options: [.initial, .new]) { [weak self] l, _ in
                let shown = l.isReadyForDisplay
                DispatchQueue.main.async { self?.poster.isHidden = shown }
            }
            // アプリに戻ったら続きから流す（裏に回ると止まる）
            back = NotificationCenter.default.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil,
                                                          queue: .main) { [weak self] _ in self?.player.play() }
        }
        required init?(coder: NSCoder) { fatalError() }

        override func layoutSubviews() {
            super.layoutSubviews()
            poster.frame = bounds
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window != nil { player.play() }
        }

        func setLoop(_ url: URL?) {
            reset()
            guard let url else { return }
            looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
            player.play()
        }

        func playOnce(_ url: URL, then loopURL: URL?) {
            reset()
            player.insert(AVPlayerItem(url: url), after: nil)
            if let loopURL {
                looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: loopURL), timeRange: .invalid,
                                        existingItemsOrdering: .loopingItemsFollowExistingItems)
            }
            player.play()
        }

        private func reset() {
            looper?.disableLooping()
            looper = nil
            player.removeAllItems()
        }

        deinit {
            if let back { NotificationCenter.default.removeObserver(back) }
        }
    }
}
