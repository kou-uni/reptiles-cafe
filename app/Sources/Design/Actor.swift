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
    /// ループの最初のコマの止め絵（actor-<種>-<ループ>.png）。動画が出るまでの下敷きと、動きを減らす設定のときの姿
    static func poster(_ sp: Species, _ loop: Act = .idle) -> UIImage? {
        let name = "actor-\(sp.rawValue)-\(loop.loops ? loop.rawValue : "idle")"
        return Bundle.main.path(forResource: name, ofType: "png").flatMap(UIImage.init(contentsOfFile:))
            ?? Bundle.main.path(forResource: "actor-\(sp.rawValue)-idle", ofType: "png").flatMap(UIImage.init(contentsOfFile:))
    }

    /// さわったときに動画を流すか。寝ている・寒い・暑いのときは、起きた姿の動画に飛ばず、その場で震えるだけ
    static func plays(_ action: Act?, over loop: Act) -> Bool {
        guard let action else { return false }
        return action != .tap || loop == .idle
    }
}

/// 役者を「体の枠」で置く。外から見える大きさは体の幅×高さで、足もとが枠の下端。
/// 動画（正方形）は体の枠より大きいので、はみ出したまま重ねる。止め絵はいまのループの最初のコマ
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
                    if let p = Act.poster(species, loop) { Image(uiImage: p).resizable().scaledToFit() }
                }
                .frame(width: side, height: side)
                .offset(x: side * (0.5 - box.midX), y: side * (0.5 - box.midY))
                .allowsHitTesting(false)
            }
            .shiver(trigger, amount: height)
    }
}

extension View {
    /// さわった瞬間の「ブルっ」。足もとを支点に、横へ小刻みに震えて縮む（動画が始まるまでの間も、すぐ返事をする）
    func shiver(_ trigger: Int, amount: CGFloat) -> some View {
        keyframeAnimator(initialValue: Shiver(), trigger: trigger) { v, k in
            v.scaleEffect(x: k.sx, y: k.sy, anchor: .bottom).offset(x: k.x)
        } keyframes: { _ in
            let d = min(amount * 0.025, 4)
            KeyframeTrack(\.x) {
                LinearKeyframe(d, duration: 0.04)
                LinearKeyframe(-d, duration: 0.06)
                LinearKeyframe(d * 0.6, duration: 0.06)
                LinearKeyframe(-d * 0.3, duration: 0.06)
                SpringKeyframe(0, duration: 0.15)
            }
            KeyframeTrack(\.sy) {
                CubicKeyframe(0.93, duration: 0.07)
                SpringKeyframe(1, duration: 0.3, spring: .bouncy)
            }
            KeyframeTrack(\.sx) {
                CubicKeyframe(1.05, duration: 0.07)
                SpringKeyframe(1, duration: 0.3, spring: .bouncy)
            }
        }
    }
}

struct Shiver { var x: CGFloat = 0; var sx: CGFloat = 1; var sy: CGFloat = 1 }

private struct ActorPlayer: UIViewRepresentable {
    var species: Species
    var loop: Act
    var action: Act?
    var trigger: Int

    func makeUIView(context: Context) -> PlayerView {
        let v = PlayerView(poster: Act.poster(species, loop))
        v.show(once: nil, loop: loop.url(species))
        context.coordinator.last = (loop, trigger)
        return v
    }

    func updateUIView(_ v: PlayerView, context: Context) {
        let (lastLoop, lastTrigger) = context.coordinator.last
        context.coordinator.last = (loop, trigger)
        if trigger != lastTrigger, Act.plays(action, over: loop), let url = action?.url(species) {
            // 寝ている・寒い・暑いときの記録は、起きて反応してから、ゆっくり元の様子へ戻る
            if loop == .idle { v.show(once: url, loop: loop.url(species)) }
            else { v.show(once: url, loop: Act.idle.url(species), then: loop.url(species)) }
        } else if loop != lastLoop {
            v.show(once: nil, loop: loop.url(species))
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }
    final class Coordinator { var last: (Act, Int) = (.idle, 0) }

    /// 動画を差し替えるときは、新しい層で最初のコマが出るのを待ってから入れ替える（途中で空白や止め絵が挟まらない）。
    /// さわった反応は、その場で切り替える。待機ループは途中で姿が動いているので、溶かすと2匹が重なって見える。
    /// 切り替えの段差は、同時に始まる「ブルっ」が隠す。気分が変わる（寝る・寒い）ときだけ、ゆっくり溶かす
    final class PlayerView: UIView {
        private final class Slot {
            let player = AVQueuePlayer()
            let layer = AVPlayerLayer()
            var looper: AVPlayerLooper?
            var ready: NSKeyValueObservation?
            var once: (url: URL, item: AVPlayerItem)?
            /// 1回だけの動きを、まだ流している途中か
            func playing(_ url: URL) -> Bool { once?.url == url && player.currentItem === once?.item }

            init() {
                player.isMuted = true
                player.preventsDisplaySleepDuringVideoPlayback = false
                layer.player = player
                layer.videoGravity = .resizeAspect
                layer.backgroundColor = UIColor.clear.cgColor
                layer.opacity = 0
            }

            var ended: NSObjectProtocol?

            func stop() {
                if let ended { NotificationCenter.default.removeObserver(ended) }
                ended = nil
                ready = nil
                looper?.disableLooping()
                looper = nil
                player.pause()
                player.removeAllItems()
                layer.removeFromSuperlayer()
            }
        }

        private var front: Slot?
        private var pending: Slot?
        private let poster = UIImageView()
        private var back: NSObjectProtocol?

        init(poster image: UIImage?) {
            super.init(frame: .zero)
            isOpaque = false
            backgroundColor = .clear
            isUserInteractionEnabled = false
            poster.image = image
            poster.contentMode = .scaleAspectFit
            addSubview(poster)
            // アプリに戻ったら続きから流す（裏に回ると止まる）
            back = NotificationCenter.default.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil,
                                                          queue: .main) { [weak self] _ in self?.front?.player.play() }
        }
        required init?(coder: NSCoder) { fatalError() }

        override func layoutSubviews() {
            super.layoutSubviews()
            poster.frame = bounds
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            front?.layer.frame = bounds
            pending?.layer.frame = bounds
            CATransaction.commit()
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window != nil { front?.player.play() }
        }

        /// once を1回流してから loop を繰り返す（once が無ければ loop だけ）。
        /// then があれば、once が終わったところで then のループへ溶かして移る
        func show(once: URL?, loop: URL?, then: URL? = nil) {
            // 同じ反応を流している途中なら、頭から流し直さない（連打で姿が跳ね戻らない）
            if let once, pending?.playing(once) == true || (pending == nil && front?.playing(once) == true) { return }
            pending?.stop()
            let s = Slot()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            s.layer.frame = bounds
            layer.addSublayer(s.layer)
            CATransaction.commit()
            if let once {
                let item = AVPlayerItem(url: once)
                s.once = (once, item)
                s.player.insert(item, after: nil)
                if let then {
                    s.ended = NotificationCenter.default.addObserver(forName: AVPlayerItem.didPlayToEndTimeNotification, object: item,
                                                                     queue: .main) { [weak self, weak s] _ in
                        guard let self, let s, self.front === s || self.pending === s else { return }
                        self.show(once: nil, loop: then)
                    }
                }
            }
            if let loop {
                s.looper = AVPlayerLooper(player: s.player, templateItem: AVPlayerItem(url: loop), timeRange: .invalid,
                                          existingItemsOrdering: .loopingItemsFollowExistingItems)
            }
            pending = s
            s.ready = s.layer.observe(\.isReadyForDisplay, options: [.initial, .new]) { [weak self, weak s] l, _ in
                guard l.isReadyForDisplay else { return }
                DispatchQueue.main.async { if let self, let s { self.promote(s) } }
            }
            s.player.play()
        }

        private func promote(_ s: Slot) {
            guard pending === s else { return }
            pending = nil
            s.ready = nil
            let old = front
            front = s
            guard let old else {
                // 最初の1本：止め絵と同じ姿なので、そのまま入れ替える
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                s.layer.opacity = 1
                CATransaction.commit()
                poster.isHidden = true
                return
            }
            if s.once != nil {
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                s.layer.opacity = 1
                old.layer.opacity = 0
                CATransaction.commit()
                old.stop()
                return
            }
            CATransaction.begin()
            CATransaction.setAnimationDuration(0.35)
            CATransaction.setCompletionBlock {
                CATransaction.begin()
                CATransaction.setAnimationDuration(0.2)
                CATransaction.setCompletionBlock { old.stop() }
                old.layer.opacity = 0
                CATransaction.commit()
            }
            s.layer.opacity = 1
            CATransaction.commit()
        }

        deinit {
            if let back { NotificationCenter.default.removeObserver(back) }
            pending?.stop()
            front?.stop()
        }
    }
}
