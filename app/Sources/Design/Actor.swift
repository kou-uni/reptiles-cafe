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

/// 1匹の役者。動画があれば透明つきで重ねて流し、無ければ fallback（止め絵＋こちらの動き）を出す。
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

private struct ActorPlayer: UIViewRepresentable {
    var species: Species
    var loop: Act
    var action: Act?
    var trigger: Int

    func makeUIView(context: Context) -> PlayerView {
        let v = PlayerView()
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

    final class PlayerView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        private var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
        private let player = AVQueuePlayer()
        private var looper: AVPlayerLooper?
        private var endToken: NSObjectProtocol?

        override init(frame: CGRect) {
            super.init(frame: frame)
            isOpaque = false
            backgroundColor = .clear
            player.isMuted = true
            player.preventsDisplaySleepDuringVideoPlayback = false
            playerLayer.player = player
            playerLayer.videoGravity = .resizeAspect
            playerLayer.backgroundColor = UIColor.clear.cgColor
            isUserInteractionEnabled = false
        }
        required init?(coder: NSCoder) { fatalError() }

        func setLoop(_ url: URL?) {
            clearEnd()
            looper?.disableLooping()
            looper = nil
            player.removeAllItems()
            guard let url else { return }
            looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
            player.play()
        }

        func playOnce(_ url: URL, then loopURL: URL?) {
            clearEnd()
            looper?.disableLooping()
            looper = nil
            player.removeAllItems()
            let item = AVPlayerItem(url: url)
            player.insert(item, after: nil)
            endToken = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main) { [weak self] _ in
                self?.setLoop(loopURL)
            }
            player.play()
        }

        private func clearEnd() {
            if let t = endToken { NotificationCenter.default.removeObserver(t) }
            endToken = nil
        }

        deinit { clearEnd() }
    }
}
