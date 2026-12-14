import SwiftUI
import AVFoundation

// 3匹の名前のもとになった気配（2026-12-12 本人の名づけ）。
// とろび＝とろ火（くすんだ赤と、根元の青）／かすれ＝墨のかすれ（円相）／おぼろ＝朧月（白と、もや）。
// ぼかし・光・ゆっくりした動きは、ここにだけ使う。画面の面は平らなまま。

/// 落款（判子）。名前の気配を一字で押す
struct Seal: View {
    var species: Species
    var size: CGFloat = 22
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Text(species.seal)
            .font(Fonts.name(size * 0.62))
            .foregroundStyle(species == .crested ? Palette.sumi.opacity(0.75) : Color(hex: 0xF7F3EA))
            .frame(width: size, height: size)
            .background(species.accent, in: RoundedRectangle(cornerRadius: size * 0.2, style: .continuous))
            .overlay(   // 朱肉のかすれ：ふちを少し欠けさせる
                RoundedRectangle(cornerRadius: size * 0.2, style: .continuous)
                    .stroke(Palette.paper.opacity(0.35), style: StrokeStyle(lineWidth: size * 0.06, dash: [size * 0.5, size * 0.12, size * 0.2, size * 0.1]))
            )
            .overlay {   // 夜の墨の判子は、月明かりのふちで見せる
                if scheme == .dark && species == .leopard {
                    RoundedRectangle(cornerRadius: size * 0.2, style: .continuous).stroke(Palette.moon.opacity(0.45), lineWidth: 1)
                }
            }
            .rotationEffect(.degrees(species == .leopard ? -4 : species == .bearded ? 3 : -2))
            .accessibilityHidden(true)
    }
}

/// 1匹のうしろの気配
struct Aura: View {
    var species: Species
    var size: CGFloat
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 24)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            switch species {
            case .bearded: ember(t)
            case .leopard: enso(t)
            case .crested: moon(t)
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// とろ火：ゆっくり明るくなったり暗くなったりする熾火と、ときどき昇る火の粉（青も混ざる）
    private func ember(_ t: Double) -> some View {
        let pulse = 0.5 + 0.5 * sin(t * 2 * .pi / 3.4)
        return ZStack {
            Circle()
                .fill(RadialGradient(colors: [Palette.ember.opacity(0.42 + pulse * 0.16), Palette.ember.opacity(0)],
                                     center: .center, startRadius: 0, endRadius: size * 0.5))
                .frame(width: size, height: size)
                .offset(y: size * 0.12)
            ForEach(0..<6, id: \.self) { i in
                let period = 4.0 + Double(i) * 0.7
                let p = ((t + Double(i) * 1.37) / period).truncatingRemainder(dividingBy: 1)
                let x = sin(Double(i) * 2.1 + p * 3) * size * 0.28
                Circle()
                    .fill(i % 3 == 0 ? Palette.flame : Palette.ember)
                    .frame(width: size * (0.022 + Double(i % 2) * 0.01))
                    .offset(x: x, y: size * 0.32 - p * size * 0.72)
                    .opacity(sin(p * .pi) * 0.8)
            }
        }
    }

    /// 墨のかすれ：筆で一息に描いた円（円相）。かすれた筆あとが、ゆっくり息をする
    private func enso(_ t: Double) -> some View {
        let breathe = 0.5 + 0.5 * sin(t * 2 * .pi / 5.5)
        let inkColor = scheme == .dark ? Color(hex: 0xECE7DC) : Palette.sumi
        return ZStack {
            Circle()
                .trim(from: 0.04, to: 0.9)
                .stroke(inkColor.opacity(0.16 + breathe * 0.05),
                        style: StrokeStyle(lineWidth: size * 0.05, lineCap: .round, dash: [size * 0.34, size * 0.02, size * 0.1, size * 0.03, size * 0.05, size * 0.025]))
                .frame(width: size * 0.84, height: size * 0.84)
                .rotationEffect(.degrees(-70))
            Circle()
                .trim(from: 0.06, to: 0.62)
                .stroke(inkColor.opacity(0.07), style: StrokeStyle(lineWidth: size * 0.02, lineCap: .round))
                .frame(width: size * 0.78, height: size * 0.78)
                .rotationEffect(.degrees(-62))
        }
        .offset(y: size * 0.02)
    }

    /// 朧月：白い月と、その前をゆっくり流れるもや
    private func moon(_ t: Double) -> some View {
        let dark = scheme == .dark
        return ZStack {
            Circle()
                .fill(dark ? Palette.moon.opacity(0.85) : Palette.haze)
                .frame(width: size * 0.62)
                .blur(radius: size * 0.03)
                .offset(x: size * 0.12, y: -size * 0.12)
            ForEach(0..<3, id: \.self) { i in
                let drift = sin(t * 2 * .pi / (9 + Double(i) * 3) + Double(i)) * size * 0.14
                Capsule()
                    .fill((dark ? Color.white : Color(hex: 0xFFFDF8)).opacity(dark ? 0.16 : 0.9))
                    .frame(width: size * (0.7 - Double(i) * 0.12), height: size * 0.07)
                    .blur(radius: size * 0.025)
                    .offset(x: drift, y: -size * 0.2 + Double(i) * size * 0.13)
            }
        }
    }
}

/// 壁。昼は和紙にうすい墨のにじみ、夕方は火の色がうっすら、夜は墨の夜に朧月
struct WashiWall: View {
    var part: DayPart

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                part.wall
                switch part {
                case .night:
                    Circle().fill(Palette.moon.opacity(0.10)).frame(width: w * 0.9).blur(radius: 60)
                        .position(x: w * 0.92, y: h * 0.04)
                    Circle().fill(Palette.moon.opacity(0.10)).frame(width: 120).blur(radius: 24)
                        .position(x: w - 64, y: 250)
                    Circle().fill(Palette.moon.opacity(0.32)).frame(width: 34).blur(radius: 5)   // 朧月
                        .position(x: w - 64, y: 250)
                case .dusk:
                    Circle().fill(Palette.ember.opacity(0.10)).frame(width: w * 1.1).blur(radius: 80)
                        .position(x: w * 0.1, y: h * 0.98)
                default:
                    Circle().fill(Palette.sumi.opacity(0.035)).frame(width: w * 0.8).blur(radius: 50)
                        .position(x: w * 0.95, y: h * 0.02)
                    Circle().fill(Palette.sumi.opacity(0.03)).frame(width: w * 0.7).blur(radius: 60)
                        .position(x: w * 0.02, y: h * 0.92)
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

/// 開いた瞬間：開店ムービー（2.0秒）を1回流して店へ。どこを押しても すぐ店へ
/// 12/15 作り直し。前の幕（アイコンの3匹が窓から店へ）は、絵の尻尾が切れていて古い空色→桃色の地だった。
/// ムービーは Grok の3匹（got-o2-1）に、看板と光をこちらで重ねたもの（tools/opening-sign.py、art/grok/pack11/opening-o2-preview.mp4）。
/// 地は陽だまり（生成り→砂）。起動画面（LaunchTint）は1コマ目の真ん中の色にそろえる
struct Opening: View {
    var done: () -> Void
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var leaving = false
    @State private var landed = 0          // 看板が着いた手ごたえ
    @State private var finished = false

    static let top = Color(red: 0xFE / 255, green: 0xF8 / 255, blue: 0xEA / 255)
    static let bottom = Color(red: 0xF3 / 255, green: 0xDE / 255, blue: 0xBF / 255)
    /// 看板が輪の下に着くコマ（opening-sign.py の --drop 0.50 ＋ 落ちる 0.20）
    static let landAt = 0.70

    var body: some View {
        ZStack {
            LinearGradient(colors: [Self.top, Self.bottom], startPoint: .top, endPoint: .bottom)
            if still {
                Image("opening-still").resizable().scaledToFit()
            } else if let url = Bundle.main.url(forResource: "opening", withExtension: "mp4") {
                // 動画の1コマ目が出るまでのすき間に、同じ1コマ目を敷く（黒や空白を見せない）
                Image("opening-first").resizable().scaledToFit()
                OpeningPlayer(url: url) { finish(fade: 0.25) }
            }
        }
        .ignoresSafeArea()
        .opacity(leaving ? 0 : 1)
        .contentShape(Rectangle())
        .onTapGesture { finish(fade: 0.18) }
        .sensoryFeedback(.impact(flexibility: .solid, intensity: 0.7), trigger: landed)
        .task {
            if still {   // 動きを減らす設定：看板の出た1枚を見せて、そっと消す
                try? await Task.sleep(for: .milliseconds(900))
                finish(fade: 0.3); return
            }
            try? await Task.sleep(for: .seconds(Self.landAt))
            if !finished { landed += 1 }
        }
        .accessibilityHidden(true)
    }

    private func finish(fade: Double) {
        guard !finished else { return }
        finished = true
        greet()
        withAnimation(.easeOut(duration: fade)) { leaving = true } completion: { done() }
    }

    /// 店の3匹に「いらっしゃい」の跳ねを頼む（NakamaPage が受ける）
    private func greet() { NotificationCenter.default.post(name: .cafeGreet, object: nil) }
}

/// 開店ムービーを1回だけ流す。幅に合わせて収め、上下は地の色がつなぐ。音は無い
private struct OpeningPlayer: UIViewRepresentable {
    let url: URL
    var ended: () -> Void

    final class Host: UIView {
        override static var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
        var token: NSObjectProtocol?
        deinit { if let token { NotificationCenter.default.removeObserver(token) } }
    }

    func makeUIView(context: Context) -> Host {
        let v = Host()
        v.backgroundColor = .clear
        let item = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: item)
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
        v.playerLayer.player = player
        v.playerLayer.videoGravity = .resizeAspect   // 切らずに収める。上下の余りは同じ色の地（輪と看板が端で切れたため）
        v.token = NotificationCenter.default.addObserver(forName: AVPlayerItem.didPlayToEndTimeNotification, object: item, queue: .main) { _ in ended() }
        player.play()
        return v
    }

    func updateUIView(_ uiView: Host, context: Context) {}
}

extension Notification.Name {
    /// 開店の幕が開いた。店の3匹が、少しずつずれて跳ねる
    static let cafeGreet = Notification.Name("cafe.greet")
}

#Preview {
    VStack(spacing: 20) {
        HStack { ForEach(Species.allCases) { sp in ZStack { Aura(species: sp, size: 110); Critter(species: sp, size: 90) } } }
        HStack { ForEach(Species.allCases) { Seal(species: $0, size: 40) } }
    }
    .padding().background(Palette.paper)
}
