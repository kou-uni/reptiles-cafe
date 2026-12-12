import AVFoundation
import SwiftUI

/// お祝い：ふつうのフンが 3・5・7・10…回 続いたとき。動画はここだけ（音は外してある）。
/// 短く・どこを触っても閉じる。ほめるのは「続いた」ことだけ（記録の回数はほめない）
struct Celebration: View {
    var species: Species
    var name: String
    var streak: Int
    var done: () -> Void
    @State private var shown = false
    @State private var start = Date.now

    var body: some View {
        ZStack {
            Color.black.opacity(shown ? 0.38 : 0).ignoresSafeArea()
            VStack(spacing: 14) {
                Group {
                    if Bundle.main.url(forResource: "cheer-\(species.rawValue)", withExtension: "mp4") != nil {
                        LoopVideo(name: "cheer-\(species.rawValue)")
                    } else {
                        Critter(species: species, mood: .comfy, size: 220, reaction: .cheer)
                    }
                }
                .frame(width: 250, height: 250)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                VStack(spacing: 6) {
                    HStack(spacing: 8) {
                        Seal(species: species, size: 22)
                        Text("\(name)").font(Fonts.mincho(20)).foregroundStyle(Palette.ink)
                    }
                    Text("ふつうが \(streak)回 つづいた")
                        .font(Fonts.mincho(26)).foregroundStyle(Palette.ink)
                    Text(Speech.reacted(species, .cheer)).font(Fonts.maru(14)).foregroundStyle(Palette.inkSoft)
                }
                Text("さわると とじます").font(Fonts.maru(11)).foregroundStyle(Palette.inkSoft.opacity(0.8))
            }
            .padding(22)
            .background(Palette.paper, in: RoundedRectangle(cornerRadius: 34, style: .continuous))
            .environment(\.colorScheme, .light)   // 動画の地が白いので、札は昼の紙で
            .scaleEffect(shown ? 1 : 0.6)
            .opacity(shown ? 1 : 0)
            .rotationEffect(.degrees(shown ? 0 : -6))
            Burst(species: species, start: start)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: close)
        .onAppear {
            start = .now
            withAnimation(.spring(duration: 0.55, bounce: 0.38)) { shown = true }
        }
        .sensoryFeedback(.success, trigger: shown)
        .task {   // 動画2回ぶんで自動で閉じる
            try? await Task.sleep(for: .seconds(16))
            close()
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("さわると閉じます")
    }

    private func close() {
        withAnimation(.easeIn(duration: 0.22)) { shown = false }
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
    }
}
