import SwiftUI

enum GameTab: String, CaseIterable {
    case nakama, nozoku, heya

    var title: String {
        switch self {
        case .nakama: "なかま"
        case .nozoku: "みまもる"   // 12/14 本人「のぞくは変なので、見守るとかに」
        case .heya: "へや"
        }
    }

    var icon: String {
        switch self {
        case .nakama: "rectangle.portrait.on.rectangle.portrait.angled.fill"
        case .nozoku: "video.fill"
        case .heya: "house.fill"
        }
    }

}

/// 下のタブ。白い帯に3つ。いまの部屋は色の板が持ち上がる
struct GameTabBar: View {
    @Binding var tab: GameTab
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 6) {
            ForEach(GameTab.allCases, id: \.self) { t in
                Button { if tab != t { Sfx.play(.tab) }; tab = t } label: {
                    VStack(spacing: 3) {
                        Image(systemName: t.icon)
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundStyle(tab == t ? Palette.cream : Palette.inkSoft)
                            .frame(height: 24)
                        Text(t.title).font(Fonts.button(12))
                            .foregroundStyle(tab == t ? Palette.cream : Palette.inkSoft)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background {
                        if tab == t {
                            RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Palette.walnut)
                                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(Palette.brass.opacity(0.55), lineWidth: 1))
                                .shadow(color: Palette.walnut.opacity(0.25), radius: 5, x: 0, y: 3)
                                .matchedGeometryEffect(id: "tab", in: ns)
                        }
                    }
                }
                .buttonStyle(SquishStyle())
                .accessibilityLabel(t.title)
                .accessibilityAddTraits(tab == t ? .isSelected : [])
            }
        }
        .padding(.horizontal, 12).padding(.top, 12).padding(.bottom, 30)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                .fill(Palette.paper)
                .overlay(alignment: .top) {
                    UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                        .strokeBorder(Palette.line, lineWidth: 2)
                }
                .shadow(color: Palette.ink.opacity(0.08), radius: 0, x: 0, y: -3)
        }
        .sensoryFeedback(.selection, trigger: tab)
        .animation(.spring(duration: 0.4, bounce: 0.45), value: tab)
    }
}

/// 地。小さな爬虫類カフェの壁。Grok の `cafe-day` / `cafe-night` があればそれを、無ければ図形で描く。
/// 板張りの壁・梁・吊りランプ（硬い光の円錐）・左の棚。counter を渡すと、下にカウンターを描く（記録のボタンが乗る）
struct GameGround: View {
    var part: DayPart
    var counter: CGFloat? = nil
    /// なかまの舞台：キャラのいない背景の板（stage-day/night）を先に使う
    var stage = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(Scenery.key) private var stored = Scenery.ny.rawValue
    @AppStorage(Scenery.dailyKey) private var daily = false

    private var scenery: Scenery { Scenery.current(stored, daily: daily) }

    var body: some View {
        let night = part == .night
        ZStack {
            if stage, Stage.hasPlate {
                // なかまの舞台：深さでずらす板（傾けると奥行きが出る）。夜は動く板も同じ板の上で流す
                // 景色を変えたら、新しい板を上に重ねて溶かす（設定のシートの上から、店が入れ替わるのが見える）
                ParallaxPlate(part: part, scenery: scenery, moving: !reduceMotion)
                    .modifier(WatchCamera(frame: CGRect(origin: .zero, size: UIScreen.main.bounds.size)))
                    .id(scenery)
                    .transition(.opacity)
            } else if let ui = Stage.image(part, scenery) {
                // 絵は画面に合わせて敷くだけ。scaledToFill のままだと、絵の幅が画面の幅を押し広げる
                Color.clear.overlay {
                    Image(uiImage: ui).resizable().scaledToFill()
                        // なかま以外（みまもる・へや・おるすばん）は、同じ店をぼかして紙を1枚かぶせる。札の字が読めるように
                        .blur(radius: stage ? 0 : 10, opaque: true)
                }
                .clipped()
                // 昼は陽だまり（生成り→砂）。紙を薄くかぶせると窓の空色と混ざって灰色ににごったため（12/15 docs/design/color-concept.md）
                .overlay {
                    if !stage {
                        if night { Palette.night.opacity(0.55) }
                        else { LinearGradient(colors: [Palette.paper, Palette.home], startPoint: .top, endPoint: .bottom).opacity(0.72) }
                    }
                }
            } else {
                TimelineView(.animation(minimumInterval: 1 / 20)) { tl in
                    Canvas { ctx, size in
                        Cafe(size: size, night: night, dusk: part == .dusk, t: tl.date.timeIntervalSinceReferenceDate, counter: counter)
                            .draw(&ctx)
                    }
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .animation(.spring(duration: 0.5), value: counter)
        .animation(.easeInOut(duration: 0.7), value: scenery)
    }
}

/// 図形で描くカフェ
struct Cafe {
    var size: CGSize
    var night: Bool
    var dusk: Bool
    var t: Double
    var counter: CGFloat?

    func c(_ day: UInt32, _ nite: UInt32) -> Color { Color(hex: night ? nite : day) }

    func draw(_ ctx: inout GraphicsContext) {
        let w = size.width, h = size.height
        // 板張りの壁
        let pw: CGFloat = 44
        var i = 0
        var x: CGFloat = -8
        while x < w {
            let r = CGRect(x: x, y: 0, width: pw, height: h)
            ctx.fill(Path(r), with: .color(i.isMultiple(of: 2) ? c(0xE8B377, 0x4C3027) : c(0xE1A86B, 0x452B22)))
            // 木目：板ごとに決まった位置に細い線と節
            let gx = x + pw * (0.3 + CGFloat(i * 37 % 40) / 100)
            var g = Path()
            g.move(to: CGPoint(x: gx, y: 0))
            for k in stride(from: 0.0, through: Double(h), by: 60) {
                g.addLine(to: CGPoint(x: gx + CGFloat(sin(k / 90 + Double(i))) * 3, y: CGFloat(k)))
            }
            ctx.stroke(g, with: .color(c(0xD39557, 0x3C251D)), lineWidth: 1.4)
            let ky = h * (0.15 + CGFloat(i * 53 % 70) / 100)
            ctx.stroke(Path(ellipseIn: CGRect(x: gx - 4, y: ky, width: 9, height: 14)), with: .color(c(0xC9874A, 0x382219)), lineWidth: 1.6)
            ctx.fill(Path(CGRect(x: x, y: 0, width: 2.5, height: h)), with: .color(c(0xB8743C, 0x2C1A13)))
            x += pw; i += 1
        }
        if dusk { ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: 0xF08A3C).opacity(0.12))) }
        if night { ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: 0x1A0E14).opacity(0.18))) }

        // 梁
        let beam = CGRect(x: -4, y: 0, width: w + 8, height: 64)
        ctx.fill(Path(beam), with: .color(c(0x9A5A2E, 0x3A2418)))
        ctx.fill(Path(CGRect(x: -4, y: 52, width: w + 8, height: 6)), with: .color(c(0xB87444, 0x4E3020)))
        ctx.stroke(Path(CGRect(x: -4, y: 58, width: w + 8, height: 0)), with: .color(Color(hex: 0x2B1A12)), lineWidth: 2.5)

        // 左の棚：鉢と多肉
        let sy = h * 0.56
        let shelf = Path(roundedRect: CGRect(x: -10, y: sy, width: 72, height: 10), cornerRadius: 3)
        ctx.fill(shelf, with: .color(c(0x9A5A2E, 0x5A3524)))
        ctx.stroke(shelf, with: .color(Color(hex: 0x2B1A12)), lineWidth: 2)
        var pot = Path()
        pot.move(to: CGPoint(x: 14, y: sy)); pot.addLine(to: CGPoint(x: 10, y: sy - 24))
        pot.addLine(to: CGPoint(x: 42, y: sy - 24)); pot.addLine(to: CGPoint(x: 38, y: sy)); pot.closeSubpath()
        for (a, l) in [(-2.2, 20.0), (-1.57, 24.0), (-0.9, 20.0), (-2.7, 14.0), (-0.45, 14.0)] {
            var leaf = Path()
            let o = CGPoint(x: 26, y: sy - 24)
            let tip = CGPoint(x: o.x + CGFloat(cos(a)) * CGFloat(l), y: o.y + CGFloat(sin(a)) * CGFloat(l))
            leaf.move(to: o)
            leaf.addQuadCurve(to: tip, control: CGPoint(x: o.x + CGFloat(cos(a + 0.5)) * CGFloat(l) * 0.6, y: o.y + CGFloat(sin(a + 0.5)) * CGFloat(l) * 0.6))
            leaf.addQuadCurve(to: o, control: CGPoint(x: o.x + CGFloat(cos(a - 0.5)) * CGFloat(l) * 0.6, y: o.y + CGFloat(sin(a - 0.5)) * CGFloat(l) * 0.6))
            ctx.fill(leaf, with: .color(c(0x6CC24A, 0x3E8A38)))
            ctx.stroke(leaf, with: .color(Color(hex: 0x2B1A12)), lineWidth: 1.8)
        }
        ctx.fill(pot, with: .color(c(0xE0603A, 0xA8462A)))
        ctx.stroke(pot, with: .color(Color(hex: 0x2B1A12)), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
        ctx.fill(Path(CGRect(x: 9, y: sy - 26, width: 34, height: 6)), with: .color(c(0xF07A50, 0xB8502E)))
        ctx.stroke(Path(CGRect(x: 9, y: sy - 26, width: 34, height: 6)), with: .color(Color(hex: 0x2B1A12)), lineWidth: 2)

        // 吊りランプ：両端に1つずつ。光は硬い円錐（ぼかさない）
        for (lx, drop, phase) in [(w * 0.085, h * 0.25, 0.0), (w * 0.915, h * 0.2, 1.7)] {
            let sway = CGFloat(sin(t * 0.8 + phase)) * 2.5
            let top = CGPoint(x: lx, y: 58)
            let bot = CGPoint(x: lx + sway, y: drop)
            var cord = Path(); cord.move(to: top); cord.addLine(to: bot)
            ctx.stroke(cord, with: .color(Color(hex: 0x2B1A12)), lineWidth: 2)
            // 光の円錐
            var cone = Path()
            cone.move(to: CGPoint(x: bot.x - 16, y: bot.y + 26))
            cone.addLine(to: CGPoint(x: bot.x + 16, y: bot.y + 26))
            cone.addLine(to: CGPoint(x: bot.x + 78, y: bot.y + 26 + h * 0.3))
            cone.addLine(to: CGPoint(x: bot.x - 78, y: bot.y + 26 + h * 0.3))
            cone.closeSubpath()
            let glow = night ? 0.22 + 0.03 * sin(t * 3 + phase) : 0.13
            ctx.fill(cone, with: .color(Color(hex: 0xFFD36A).opacity(glow)))
            // かさ
            var shade = Path()
            shade.move(to: CGPoint(x: bot.x - 7, y: bot.y))
            shade.addLine(to: CGPoint(x: bot.x + 7, y: bot.y))
            shade.addQuadCurve(to: CGPoint(x: bot.x + 24, y: bot.y + 26), control: CGPoint(x: bot.x + 20, y: bot.y + 6))
            shade.addLine(to: CGPoint(x: bot.x - 24, y: bot.y + 26))
            shade.addQuadCurve(to: CGPoint(x: bot.x - 7, y: bot.y), control: CGPoint(x: bot.x - 20, y: bot.y + 6))
            shade.closeSubpath()
            ctx.fill(shade, with: .color(Color(hex: 0x1FA59A)))
            ctx.fill(Path(CGRect(x: bot.x - 3, y: bot.y + 2, width: 4, height: 20)), with: .color(Color(hex: 0x5CD0C2)))
            ctx.stroke(shade, with: .color(Color(hex: 0x2B1A12)), style: StrokeStyle(lineWidth: 2.2, lineJoin: .round))
            let bulb = CGRect(x: bot.x - 8, y: bot.y + 20, width: 16, height: 12)
            if night {
                ctx.fill(Path(ellipseIn: bulb.insetBy(dx: -8, dy: -7)), with: .color(Color(hex: 0xFFD36A).opacity(0.35)))
            }
            ctx.fill(Path(ellipseIn: bulb), with: .color(Color(hex: 0xFFF2B8)))
            ctx.stroke(Path(ellipseIn: bulb), with: .color(Color(hex: 0x2B1A12)), lineWidth: 1.8)
        }

        // カウンター
        if let ch = counter {
            let top = h - ch
            ctx.fill(Path(CGRect(x: -4, y: top + 14, width: w + 8, height: ch)), with: .color(c(0x8F5228, 0x4A2B1C)))
            var p = Path()
            for k in stride(from: CGFloat(30), to: w, by: 66) {
                p.addRect(CGRect(x: k, y: top + 30, width: 44, height: ch - 40))
            }
            ctx.stroke(p, with: .color(c(0x74401C, 0x3A2014)), lineWidth: 2.5)
            let board = Path(roundedRect: CGRect(x: -6, y: top, width: w + 12, height: 18), cornerRadius: 5)
            ctx.fill(board, with: .color(c(0xD08A4E, 0x7A4A2C)))
            ctx.fill(Path(CGRect(x: -6, y: top + 2, width: w + 12, height: 5)), with: .color(c(0xE8A86C, 0x93603A)))
            ctx.stroke(board, with: .color(Color(hex: 0x2B1A12)), lineWidth: 2.5)
            ctx.fill(Path(CGRect(x: -4, y: top + 18, width: w + 8, height: 6)), with: .color(Color(hex: 0x2B1A12).opacity(0.25)))
        }
    }
}
