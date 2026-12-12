import AVFoundation
import SwiftUI

/// お祝い：ふつうのフンが 3・5・7・10…回 続いたとき。ゲームの「開封」に倣って、段を踏んで見せる：
/// ①画面がその子の色で満ちて光の筋が回る ②札がくるっと回って現れる ③数字と「たっせい！」が弾む。
/// 動画はここだけ（音は外してある）。どこを触っても閉じる。ほめるのは「続いた」ことだけ
struct Celebration: View {
    var species: Species
    var name: String
    var streak: Int
    var done: () -> Void
    @State private var stage = 0
    @State private var start = Date.now

    var body: some View {
        ZStack {
            flood
            VStack(spacing: 10) {
                HStack(alignment: .lastTextBaseline, spacing: 4) {
                    GameText("\(streak)", size: 76, fill: Palette.lamp, width: 6, drop: 6, font: Fonts.number(76))
                    GameText("かい", size: 26, width: 3.5, drop: 3)
                }
                .scaleEffect(stage >= 3 ? 1 : 0.2)
                .opacity(stage >= 3 ? 1 : 0)
                GameText("ふつうが つづいた！", size: 24, width: 3.5, drop: 3)
                    .opacity(stage >= 3 ? 1 : 0)
                card
                    .padding(.top, 8)
                GameText("たっせい！", size: 40, fill: .white, width: 5, drop: 5)
                    .transformEffect(CGAffineTransform(a: 1, b: 0, c: -0.18, d: 1, tx: 10, ty: 0))
                    .rotationEffect(.degrees(-6))
                    .scaleEffect(stage >= 4 ? 1 : 2.4)
                    .opacity(stage >= 4 ? 1 : 0)
                    .padding(.top, -34)
                Text(Speech.reacted(species, .cheer)).font(Fonts.button(15)).foregroundStyle(.white)
                    .shadow(color: Palette.outline.opacity(0.6), radius: 0, x: 0, y: 2)
                    .opacity(stage >= 4 ? 1 : 0)
                Text("さわると とじます").font(Fonts.label(11)).foregroundStyle(.white.opacity(0.8))
                    .padding(.top, 6)
            }
            Burst(species: species, start: start)
        }
        .environment(\.colorScheme, .light)
        .contentShape(Rectangle())
        .onTapGesture(perform: close)
        .onAppear {
            start = .now
            Sfx.play(.celebrate)
            Task {
                for s in 1...4 {
                    if s == 3 { Sfx.play(.fanfare) }
                    withAnimation(.spring(duration: 0.55, bounce: 0.45)) { stage = s }
                    try? await Task.sleep(for: .milliseconds(s == 1 ? 200 : 380))
                }
            }
        }
        .sensoryFeedback(.success, trigger: stage == 4)
        .task {   // 動画2回ぶんで自動で閉じる
            try? await Task.sleep(for: .seconds(16))
            close()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name)、ふつうが \(streak)回 つづいた。たっせい")
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("さわると閉じます")
    }

    /// その子の色で満ちる＋回る光の筋
    private var flood: some View {
        ZStack {
            species.cardColors[1]
            TimelineView(.animation(minimumInterval: 1 / 30)) { ctx in
                let t = ctx.date.timeIntervalSince(start)
                Canvas { g, size in
                    let c = CGPoint(x: size.width / 2, y: size.height * 0.52)
                    let r = max(size.width, size.height)
                    for i in 0..<14 {
                        let a = Double(i) / 14 * 2 * .pi + t * 0.25
                        var p = Path()
                        p.move(to: c)
                        p.addLine(to: CGPoint(x: c.x + cos(a - 0.09) * r, y: c.y + sin(a - 0.09) * r))
                        p.addLine(to: CGPoint(x: c.x + cos(a + 0.09) * r, y: c.y + sin(a + 0.09) * r))
                        p.closeSubpath()
                        g.fill(p, with: .color(species.cardColors[0]))
                    }
                }
            }
        }
        .ignoresSafeArea()
        .opacity(stage >= 1 ? 1 : 0)
    }

    /// 札。くるっと回って現れる。絵のところに、お祝いの動画（あれば）
    private var card: some View {
        let w: CGFloat = 220
        return ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Palette.outline).offset(y: 6)
            RoundedRectangle(cornerRadius: 18, style: .continuous).fill(species.cardColors[1])
            RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(species.cardColors[0], lineWidth: 4).padding(4)
            VStack(spacing: 6) {
                HStack {
                    Text(name).font(Fonts.name(22)).foregroundStyle(Color(hex: 0x2B1A12))
                    Spacer()
                    ElementBadge(species: species, size: 26)
                }
                Group {
                    // ホームと同じ役者の「よろこぶ」を繰り返す。足もとを札の窓の下に
                    ActorFigure(species: species, loop: .cheer, height: 150)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        .padding(.bottom, 10)
                }
                .frame(height: 190)
                .frame(maxWidth: .infinity)
                .background(HabitatScene(species: species, tilt: .zero))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Palette.outline, lineWidth: 2))
                RarityStars(count: RarityStars.tier(streak), size: 15)
            }
            .padding(9)
            .background(Palette.cream, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(Palette.outline, lineWidth: 2).padding(8))
            .padding(8)
            RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Palette.outline, lineWidth: 2.5)
        }
        .frame(width: w, height: w * 1.36)
        .rotation3DEffect(.degrees(stage >= 2 ? 0 : 180), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
        .scaleEffect(stage >= 2 ? 1 : 0.3)
        .opacity(stage >= 2 ? 1 : 0)
    }

    private func close() {
        withAnimation(.easeIn(duration: 0.22)) { stage = 0 }
        Task {
            try? await Task.sleep(for: .milliseconds(230))
            done()
        }
    }
}

/// 音なしでくり返す動画（Resources/Video の mp4。最初と最後が同じ姿勢なので継ぎ目が見えない）
struct LoopVideo: UIViewRepresentable {
    var name: String

    func makeUIView(context: Context) -> PlayerView {
        let v = PlayerView()
        guard let url = Bundle.main.url(forResource: name, withExtension: "mp4") else { return v }
        let player = AVQueuePlayer()
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
        context.coordinator.looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
        v.playerLayer.player = player
        v.playerLayer.videoGravity = .resizeAspectFill
        player.play()
        return v
    }

    func updateUIView(_ v: PlayerView, context: Context) {}

    static func dismantleUIView(_ v: PlayerView, coordinator: Coordinator) {
        v.playerLayer.player?.pause()
        v.playerLayer.player = nil
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator { var looper: AVPlayerLooper? }

    final class PlayerView: UIView {
        override static var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
        private var back: NSObjectProtocol?

        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
            backgroundColor = .clear
            // アプリに戻ったら続きから流す（裏に回ると止まる）
            back = NotificationCenter.default.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil,
                                                          queue: .main) { [weak self] _ in self?.playerLayer.player?.play() }
        }
        required init?(coder: NSCoder) { fatalError() }
        deinit { if let back { NotificationCenter.default.removeObserver(back) } }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window != nil { playerLayer.player?.play() }
        }
    }
}
