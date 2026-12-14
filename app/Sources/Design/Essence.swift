import SwiftUI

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

/// 開いた瞬間：アイコンの3匹 → 窓が開いて店へ → 3匹が跳ねて迎える（約1.4秒。タップで飛ばせる）
struct Opening: View {
    var done: () -> Void
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var popped = false     // アイコンの3匹が、ぽんと前へ
    @State private var named = false      // 店の名前
    @State private var opened = false     // 窓が開いて、店へ入る
    @State private var leaving = false

    /// 開店の幕（12/14 作り直し。前は3つの判子を順に押す紙の幕で、本人「とてもカッコ悪い」）。
    /// アイコンを押した続きに見えるよう、アイコンと同じ空色→桃色の地に、アイコンの3匹がいる。
    /// そこにアイコンの形（角の丸い四角）の窓が開いて広がり、奥の店へ入る。入ったら、店の3匹が跳ねて迎える。
    /// 時間は HIG と各社の例から（docs/design/opening.md）：全部で約1.4秒、どこを押しても すぐ店へ。3時間あけて戻ったときだけ
    static let top = Color(red: 0xCD / 255, green: 0xE8 / 255, blue: 0xFF / 255)
    static let bottom = Color(red: 0xF9 / 255, green: 0xC6 / 255, blue: 0xD3 / 255)

    var body: some View {
        GeometryReader { g in
            let size = g.size
            let diag = (size.width * size.width + size.height * size.height).squareRoot()
            let center = CGPoint(x: size.width / 2, y: size.height * 0.44)
            let art = min(size.width * 0.74, 330)
            let hole = opened ? diag * 1.25 : 0.001
            ZStack {
                // 地：窓の形に穴が開く
                LinearGradient(colors: [Self.top, Self.bottom], startPoint: .top, endPoint: .bottom)
                    .mask {
                        Rectangle()
                            .overlay {
                                RoundedRectangle(cornerRadius: hole * 0.225, style: .continuous)
                                    .frame(width: hole, height: hole)
                                    .position(center)
                                    .blendMode(.destinationOut)
                            }
                            .compositingGroup()
                    }
                // 窓の白い縁。開くにつれて薄く
                RoundedRectangle(cornerRadius: hole * 0.225, style: .continuous)
                    .strokeBorder(.white, lineWidth: 5)
                    .frame(width: hole, height: hole)
                    .position(center)
                    .opacity(opened ? 0.9 : 1)

                VStack(spacing: 18) {
                    Image("opening-trio").resizable().scaledToFit()
                        .frame(width: art)
                        .shadow(color: Palette.outline.opacity(0.18), radius: 14, y: 8)
                        .scaleEffect(popped ? 1 : 0.86)
                    AppMark(size: 22)
                        .opacity(named && !opened ? 1 : 0)
                        .offset(y: named ? 0 : 10)
                        .animation(.easeOut(duration: 0.12), value: opened)   // 名前は窓が開く前に引く（店の上に残らない）
                }
                .position(x: center.x, y: center.y + 20)
                // 窓をくぐる：3匹は手前へ抜けていく。窓が広がって見えるよう、3匹は早めに消える
                .scaleEffect(opened ? 1.9 : 1, anchor: UnitPoint(x: 0.5, y: center.y / max(size.height, 1)))
                .opacity(opened ? 0 : 1)
                .animation(.easeIn(duration: 0.24), value: opened)
            }
            .opacity(leaving ? 0 : 1)
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture { open(now: true) }
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.6), trigger: popped)
        .task {
            if still {   // 動きを減らす設定：幕をそっと消すだけ
                popped = true; named = true
                try? await Task.sleep(for: .milliseconds(600))
                withAnimation(.easeOut(duration: 0.3)) { leaving = true }
                try? await Task.sleep(for: .milliseconds(300)); greet(); done(); return
            }
            // 時計ではなく、動きが終わったことを合図に次へ進む。冷えた起動で描画が詰まっても、窓が開くのを飛ばさない
            try? await Task.sleep(for: .milliseconds(60))   // 1コマ目（起動画面と同じ色）を一度描いてから
            withAnimation(.spring(response: 0.42, dampingFraction: 0.55)) { popped = true }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8).delay(0.18)) { named = true } completion: {
                Task {
                    try? await Task.sleep(for: .milliseconds(380))   // 名前を読む間
                    open(now: false)
                }
            }
        }
        .accessibilityHidden(true)
    }

    /// 窓を開いて店へ。押されたら途中でも すぐ開く
    private func open(now: Bool) {
        guard !opened else { return }
        withAnimation(.timingCurve(0.6, 0, 0.25, 1, duration: now ? 0.42 : 0.58)) { opened = true } completion: { done() }
        Task {
            try? await Task.sleep(for: .milliseconds(now ? 120 : 220))
            greet()
        }
    }

    /// 店の3匹に「いらっしゃい」の跳ねを頼む（NakamaPage が受ける）
    private func greet() { NotificationCenter.default.post(name: .cafeGreet, object: nil) }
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
