import SwiftUI

/// 舞台の板。キャラのいない 9:16 の背景（stage-day / stage-night）を、画面いっぱいに aspectFill で敷く。
/// 3匹の居場所は「板の上の 0〜1」で持ち、画面の座標へ写す。板を描き直したら、ここの数だけ測り直す
enum Stage {
    static let aspect: CGFloat = 9.0 / 16.0

    /// 居場所。x は足もとの中心、foot は足の着く高さ、height は体の高さ（どれも板の比）。
    /// 測り方：docs/design/grok-pack-5.md の「居場所」
    /// tag は名札を足もとからどれだけ下げるか（pt）。下の記録の盆に隠れない数にする
    struct Spot { var x: CGFloat; var foot: CGFloat; var height: CGFloat; var tag: CGFloat = 30 }

    static func spot(_ sp: Species) -> Spot {
        switch sp {
        // 12/14 パック9の板（モダンな部屋＋窓の外ニューヨーク）。tools/compose-parts.py --stage が、本人が認めた合成の絵
        // （art/grok/pack9/preview-parts-room.jpg）と同じ置き場所から出した数。板を描き直したら、それを流し直してここへ写す
        case .bearded: Spot(x: 0.2877, foot: 0.6262, height: 0.1451)   // 左：バスクライトの下、石の台の上の段
        case .leopard: Spot(x: 0.5853, foot: 0.6808, height: 0.1283, tag: 6)   // 中ほど：カウンターの上、シェルター（右）の手前。
                                                                                // 12/15 0.6964→0.6808：選ぶと名札が記録の盆に隠れたため、体を上げて名札も詰めた（上げすぎると本棚にかぶる）
        case .crested: Spot(x: 0.6845, foot: 0.4548, height: 0.1451)   // 右上：棚の前を横切る枝の上（足を枝に少し沈める）
        }
    }

    /// 傾けて板をずらしても縁が見えないように、画面より少しだけ大きく敷く
    static let overscan: CGFloat = 1.03

    /// 寄り：画面いっぱいに敷いた大きさから、さらにこの倍率で大きくする。
    /// 寄っても動かない点は、画面の左端と、上から1割のところ（anchor。画面の比）。なので削れるのは右と、下（カウンターの前の板）。
    /// 上は寄る前とほぼ同じだけ見える（下を削りすぎると、選んだかすれの名札が下の記録の札に当たる）
    /// 2026-12-13 本人「空白が目立つので、ちょっと寄れないかな。右側を少し削っていいから。後、下側をちょっと削っていいから」
    /// 12/14 パック9：寄っても動かない点を (0.346, 0.731) に。画面の上から札の手前（0〜631pt、iPhone 16 Pro）が、
    /// 合成の絵の切り方（板の x 0.139〜0.829・y 0.107〜0.717）と一致する（docs/design/grok-pack-9.md）
    static let zoom: CGFloat = 1.15
    static let anchor = CGPoint(x: 0.346, y: 0.731)

    /// 板が画面に敷かれたときの矩形（画面の座標）。縦長の画面では左右が少し切れ、寄りの分だけ右と下がさらに切れる
    static func plate(in screen: CGSize) -> CGRect {
        let h = max(screen.height, screen.width / aspect) * overscan
        let w = h * aspect
        let a = CGPoint(x: screen.width * anchor.x, y: screen.height * anchor.y)
        return CGRect(x: a.x + ((screen.width - w) / 2 - a.x) * zoom, y: a.y + ((screen.height - h) / 2 - a.y) * zoom,
                      width: w * zoom, height: h * zoom)
    }

    static func image(_ part: DayPart, _ scenery: Scenery = .current()) -> UIImage? {
        UIImage(named: scenery.plate(part))
    }

    static var hasPlate: Bool { image(.day) != nil }

    /// 動く板（Resources/Video/stage-<時>.mp4）。無い時間帯は止め絵だけ
    static func video(_ part: DayPart) -> String? {
        let name = part == .night ? "stage-night" : "stage-day"
        return Bundle.main.url(forResource: name, withExtension: "mp4") == nil ? nil : name
    }

    /// 台の天板の高さ（画面の下からの距離）。板が無いときに描くカフェの台を、足もとに合わせる
    static func counter(in screen: CGSize) -> CGFloat {
        let r = plate(in: screen)
        return screen.height - (r.minY + r.height * 0.62)
    }
}

/// なかまの舞台。背景の板の上で、3匹がそれぞれの居場所にいる。
/// 選んでいない子をタップ → その子を選ぶ（跳ねる）。選んでいる子をタップ → 記録帳を開く
struct CafeStage: View {
    var members: [Animal]
    var mood: (Animal) -> Mood
    var reaction: [String: Reaction]
    var hop: [String: Int]
    /// 迎えの跳ね（開店の幕のあと）。跳ねるだけで、紙吹雪は出さない
    var wave: [String: Int] = [:]
    @Binding var focus: String?
    var line: String
    var open: (Animal) -> Void
    var poke: (Animal) -> Void
    @Environment(Watch.self) private var watch

    var body: some View {
        GeometryReader { geo in
            let g = geo.frame(in: .global)
            let screen = UIScreen.main.bounds.size
            let plate = Stage.plate(in: screen).offsetBy(dx: -g.minX, dy: -g.minY)
            ZStack(alignment: .topLeading) {
                if !Stage.hasPlate { StageProps(plate: plate) }
                // 奥（枝の上）から手前へ
                ForEach(members.sorted { Stage.spot($0.kind).foot < Stage.spot($1.kind).foot }) { a in
                    actor(a, plate: plate, bounds: geo.size)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            .modifier(WatchCamera(frame: g))
        }
    }

    private func actor(_ a: Animal, plate: CGRect, bounds: CGSize) -> some View {
        let s = Stage.spot(a.kind)
        let box = Act.box(a.kind)
        let h = plate.height * s.height          // 体の高さ
        let w = h * box.width / box.height       // 体の幅
        let foot = CGPoint(x: plate.minX + plate.width * s.x, y: plate.minY + plate.height * s.foot)
        let on = focus == a.id && !watch.on
        let away = watch.on && watch.who != a.kind   // みまもりで寄っていない子は、ピントの外
        return ParallaxBox(depth: StageDepth.foot(a.kind, night: DayPart() == .night)) {
          ZStack(alignment: .bottom) {
            // 足もとの影と、選んでいる印の輪
            Ellipse().fill(Palette.outline.opacity(0.25))
                .frame(width: w * 0.7, height: h * 0.1)
                .offset(y: h * 0.035)
            if on { SelectRing(color: a.kind.accent).frame(width: w * 0.86, height: h * 0.18).offset(y: h * 0.08) }
            ActorFigure(species: a.kind, loop: Act.loop(for: mood(a)), action: Act.once(for: reaction[a.id]) ?? .tap,
                        trigger: (hop[a.id] ?? 0) + (wave[a.id] ?? 0), height: h)
                // 夜は部屋の灯りが消えている（板は compose-parts.py の夜の色）。役者だけ昼の明るさだと、貼ったように浮く。
                // 板ほどは暗くせず、青へ少し寄せる（白い2匹が夜の部屋に沈みつつ、見分けられる濃さ。12/14）
                .colorMultiply(DayPart() == .night ? Color(red: 0.72, green: 0.76, blue: 0.94) : .white)
            Pop(kind: reaction[a.id], trigger: hop[a.id] ?? 0, size: h * 0.9)
                .frame(width: w, height: h)
        }
        .frame(width: w, height: h)
        .overlay(alignment: .bottom) {
            if on { NameTag(animal: a).offset(y: h * 0.1 + s.tag).transition(.scale(0.6).combined(with: .opacity)) }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            Haptics.brr()
            if on { Sfx.play(.open); open(a) } else { poke(a) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(a.name)
        .accessibilityHint(on ? "記録帳を開きます" : "この子を選びます")
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
        }
        .blur(radius: away ? 4 : 0)
        .animation(.easeInOut(duration: 1.2), value: away)
        .position(x: foot.x, y: foot.y - h / 2)
        .overlay {
            if on { bubble(a.kind, asleep: mood(a) == .sleepy, foot: foot, w: w, h: h, bounds: bounds) }
        }
        .animation(.spring(duration: 0.35, bounce: 0.4), value: on)
    }

    /// 吹き出しのしっぽが指す点（体の枠の中の比。左上が 0,0）。枠は全部の動きを包む大きさなので、寝ていると顔は下にある。
    /// 12/14 シミュレーターの昼（寝）と夜（起き）の絵で合わせた。side は顔の横に出す子（頭の上だと照明にかかり、体から離れて見えた）
    private static func mouth(_ sp: Species, asleep: Bool) -> (x: CGFloat, y: CGFloat, side: Bool) {
        switch (sp, asleep) {
        case (.bearded, false): (0.95, 0.36, true)
        case (.bearded, true):  (0.90, 0.60, true)
        case (.crested, false): (0.72, 0.06, false)
        case (.crested, true):  (0.78, 0.56, false)
        case (.leopard, _):     (0.32, 0.12, false)
        }
    }

    /// 吹き出し。しっぽの先を顔に置き、札は画面の中に収める。収めてずれた分は、しっぽを動かして顔を指したままにする
    private func bubble(_ sp: Species, asleep: Bool, foot: CGPoint, w: CGFloat, h: CGFloat, bounds: CGSize) -> some View {
        let m = Self.mouth(sp, asleep: asleep)
        let tip = CGPoint(x: foot.x - w / 2 + w * m.x, y: foot.y - h + h * m.y)
        let size: CGFloat = 13
        let estW = min(min(220, bounds.width - 40), CGFloat(line.count) * size * 1.05 + size * 1.8)
        let estH = size * 1.3 + size                         // 字1行＋上下の余白
        let drop = size * 1.08                               // 札の下からしっぽの先まで
        let want = m.side ? tip.x + estW * 0.32 : tip.x       // 横に出す子は、しっぽが札の左寄りに来る
        let x = min(max(want, estW / 2 + 10), bounds.width - estW / 2 - 10)
        let y = max(tip.y - drop - estH / 2, 30)
        let tailX = min(max(tip.x - x, -estW / 2 + size * 1.3), estW / 2 - size * 1.3)
        return Bubble(text: line, size: size, tailX: tailX)
            .frame(maxWidth: estW + 20)
            .fixedSize(horizontal: false, vertical: true)
            .position(x: x, y: y)
            .id(line)
            .transition(.asymmetric(insertion: .scale(scale: 0.6, anchor: .bottom).combined(with: .opacity),
                                    removal: AnyTransition.opacity.animation(.linear(duration: 0.06))))
            .animation(.spring(duration: 0.4, bounce: 0.45), value: line)
            .allowsHitTesting(false)
    }
}

/// 動画がまだ無い子の止め絵。Grok の決めポーズ（hero-<種>）があればそれ、無ければ図形のキャラ
private struct StillActor: View {
    var species: Species
    var mood: Mood
    var reaction: Reaction?
    var height: CGFloat
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var breathe = false

    var body: some View {
        Group {
            if mood == .comfy || reaction != nil, let ui = UIImage(named: "hero-\(species.rawValue)") {
                Image(uiImage: ui).resizable().scaledToFit()
                    .compositingGroup()
                    .shadow(color: Palette.outline, radius: 0, x: 1.5, y: 0)
                    .shadow(color: Palette.outline, radius: 0, x: -1.5, y: 0)
                    .shadow(color: Palette.outline, radius: 0, x: 0, y: 1.5)
            } else {
                Critter(species: species, mood: mood, size: height * 0.95, reaction: reaction)
            }
        }
        .frame(maxHeight: .infinity, alignment: .bottom)
        // 止め絵は息だけ（理由の見えない首振りはしない）
        .scaleEffect(x: 1, y: breathe ? 1.018 : 1, anchor: .bottom)
        .onAppear {
            guard !still else { return }
            withAnimation(.easeInOut(duration: mood == .sleepy ? 2.4 : 1.6).repeatForever()) { breathe = true }
        }
    }
}

/// 選んでいる子の足もとの輪。ゲームの「いまこの子」の印
private struct SelectRing: View {
    var color: Color
    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        ZStack {
            Ellipse().strokeBorder(Palette.outline, lineWidth: 5)
            Ellipse().strokeBorder(color, lineWidth: 3)
        }
        .scaleEffect(pulse ? 1.06 : 0.96)
        .onAppear {
            guard !still else { return }
            withAnimation(.easeInOut(duration: 0.7).repeatForever()) { pulse = true }
        }
    }
}

/// 選んでいる子の名札。種の色の帯に縁取りの名前
private struct NameTag: View {
    var animal: Animal

    var body: some View {
        let c = animal.kind.cardColors
        GameText(animal.name, size: 14, fill: .white, width: 2, drop: 1.5)
            .padding(.horizontal, 18).frame(height: 28)
            .background {
                ZStack {
                    Ribbon().fill(Palette.outline).offset(y: 3)
                    Ribbon().fill(c.first ?? animal.kind.accent)
                    Ribbon().stroke(Palette.outline, lineWidth: 2)
                }
            }
            .fixedSize()
            .allowsHitTesting(false)
    }
}

/// 板がまだ無いときの小道具：左の岩とヒートランプ、右の隠れ家、右上の枝。
/// 板と同じ居場所に置くので、板が届いたら外すだけで済む
private struct StageProps: View {
    var plate: CGRect

    var body: some View {
        Canvas { ctx, _ in
            let P = { (x: CGFloat, y: CGFloat) in CGPoint(x: plate.minX + plate.width * x, y: plate.minY + plate.height * y) }
            let u = plate.height
            let ink = GraphicsContext.Shading.color(Palette.outline)
            func blob(_ p: Path, _ fill: Color, shadow: Path? = nil, shade: Color? = nil, light: Path? = nil, lightColor: Color = .white) {
                ctx.fill(p.offsetBy(dx: 0, dy: u * 0.006), with: ink)          // 下の厚み
                ctx.fill(p, with: .color(fill))
                if let shadow, let shade { ctx.drawLayer { l in l.clip(to: p); l.fill(shadow, with: .color(shade)) } }
                if let light { ctx.drawLayer { l in l.clip(to: p); l.fill(light, with: .color(lightColor.opacity(0.55))) } }
                ctx.stroke(p, with: ink, style: StrokeStyle(lineWidth: 3, lineJoin: .round))
            }

            // 右上の枝（壁に2つの金具で留める）
            let b0 = P(0.52, 0.385), b1 = P(0.95, 0.375)
            var branch = Path()
            branch.move(to: CGPoint(x: b0.x, y: b0.y - u * 0.012))
            branch.addQuadCurve(to: CGPoint(x: b1.x, y: b1.y - u * 0.012), control: CGPoint(x: (b0.x + b1.x) / 2, y: b0.y - u * 0.022))
            branch.addLine(to: CGPoint(x: b1.x, y: b1.y + u * 0.016))
            branch.addQuadCurve(to: CGPoint(x: b0.x, y: b0.y + u * 0.018), control: CGPoint(x: (b0.x + b1.x) / 2, y: b0.y + u * 0.008))
            branch.closeSubpath()
            for bx in [0.6, 0.86] {
                let m = P(bx, 0.392)
                blob(Path(CGRect(x: m.x - u * 0.008, y: m.y, width: u * 0.016, height: u * 0.03)), Color(hex: 0x6B6F78))
            }
            blob(branch, Color(hex: 0x9A6438),
                 shadow: Path(CGRect(x: b0.x, y: b0.y + u * 0.004, width: b1.x - b0.x, height: u * 0.02)), shade: Color(hex: 0x6E4325))
            for (lx, ly, r) in [(0.53, 0.40, -0.5), (0.55, 0.405, 0.3), (0.93, 0.39, 0.4), (0.95, 0.40, -0.2)] {
                let c = P(lx, ly)
                var leaf = Path(ellipseIn: CGRect(x: -u * 0.012, y: 0, width: u * 0.024, height: u * 0.042))
                leaf = leaf.applying(CGAffineTransform(rotationAngle: r).concatenating(.init(translationX: c.x, y: c.y)))
                blob(leaf, Color(hex: 0x5FA04A))
            }

            // 左：ヒートランプ（腕と笠）と、平たい岩
            let arm0 = P(0.04, 0.33), arm1 = P(0.30, 0.355)
            var arm = Path(); arm.move(to: arm0); arm.addLine(to: CGPoint(x: arm1.x, y: arm0.y)); arm.addLine(to: arm1)
            ctx.stroke(arm, with: ink, style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
            ctx.stroke(arm, with: .color(Color(hex: 0x8A8F99)), style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
            let lc = P(0.30, 0.365)
            var shade = Path()
            shade.move(to: CGPoint(x: lc.x - u * 0.018, y: lc.y - u * 0.012))
            shade.addLine(to: CGPoint(x: lc.x + u * 0.018, y: lc.y - u * 0.012))
            shade.addLine(to: CGPoint(x: lc.x + u * 0.04, y: lc.y + u * 0.018))
            shade.addLine(to: CGPoint(x: lc.x - u * 0.04, y: lc.y + u * 0.018))
            shade.closeSubpath()
            blob(shade, Color(hex: 0xD9483B), shadow: Path(CGRect(x: lc.x, y: lc.y - u * 0.02, width: u * 0.05, height: u * 0.05)), shade: Color(hex: 0xA83126))

            let r0 = P(0.30, 0.61)
            let rock = Path(roundedRect: CGRect(x: r0.x - u * 0.105, y: r0.y - u * 0.02, width: u * 0.21, height: u * 0.034), cornerRadius: u * 0.016)
            blob(rock, Color(hex: 0xB9A58C),
                 shadow: Path(CGRect(x: r0.x - u * 0.11, y: r0.y + u * 0.002, width: u * 0.22, height: u * 0.02)), shade: Color(hex: 0x8E7B66),
                 light: Path(roundedRect: CGRect(x: r0.x - u * 0.07, y: r0.y - u * 0.016, width: u * 0.06, height: u * 0.006), cornerRadius: u * 0.003))

            // 右：コルクの半分の丸太の隠れ家（かすれの背中側）
            let h0 = P(0.80, 0.62)
            var log = Path()
            log.move(to: CGPoint(x: h0.x - u * 0.075, y: h0.y))
            log.addCurve(to: CGPoint(x: h0.x + u * 0.075, y: h0.y),
                         control1: CGPoint(x: h0.x - u * 0.075, y: h0.y - u * 0.085), control2: CGPoint(x: h0.x + u * 0.075, y: h0.y - u * 0.085))
            log.closeSubpath()
            var mouth = Path()
            mouth.move(to: CGPoint(x: h0.x - u * 0.04, y: h0.y))
            mouth.addCurve(to: CGPoint(x: h0.x + u * 0.04, y: h0.y),
                           control1: CGPoint(x: h0.x - u * 0.04, y: h0.y - u * 0.05), control2: CGPoint(x: h0.x + u * 0.04, y: h0.y - u * 0.05))
            mouth.closeSubpath()
            blob(log, Color(hex: 0x8B5A33),
                 shadow: Path(CGRect(x: h0.x + u * 0.02, y: h0.y - u * 0.1, width: u * 0.08, height: u * 0.1)), shade: Color(hex: 0x6A4024))
            ctx.fill(mouth, with: .color(Color(hex: 0x3A2417)))
            ctx.stroke(mouth, with: ink, style: StrokeStyle(lineWidth: 2.5))
        }
        .allowsHitTesting(false)
    }
}

extension View {
    /// 記録の反応で跳ねる：沈む → 伸びて跳ぶ → 弾んで戻る
    func hop(_ trigger: Int, height: CGFloat) -> some View {
        keyframeAnimator(initialValue: CardHop(), trigger: trigger) { v, k in
            v.scaleEffect(x: k.sx, y: k.sy, anchor: .bottom)
                .rotationEffect(.degrees(k.r), anchor: .bottom)
                .offset(y: k.y)
        } keyframes: { _ in
            KeyframeTrack(\.y) {
                LinearKeyframe(0, duration: 0.09)
                SpringKeyframe(-height * 0.3, duration: 0.22, spring: .snappy)
                SpringKeyframe(0, duration: 0.55, spring: .bouncy(extraBounce: 0.3))
            }
            KeyframeTrack(\.sy) {
                CubicKeyframe(0.84, duration: 0.09)
                SpringKeyframe(1.18, duration: 0.22)
                SpringKeyframe(1, duration: 0.55, spring: .bouncy(extraBounce: 0.25))
            }
            KeyframeTrack(\.sx) {
                CubicKeyframe(1.12, duration: 0.09)
                SpringKeyframe(1.1, duration: 0.22)
                SpringKeyframe(1, duration: 0.55, spring: .bouncy(extraBounce: 0.25))
            }
            KeyframeTrack(\.r) {
                LinearKeyframe(0, duration: 0.09)
                SpringKeyframe(-7, duration: 0.22)
                SpringKeyframe(0, duration: 0.55, spring: .bouncy)
            }
        }
    }
}
