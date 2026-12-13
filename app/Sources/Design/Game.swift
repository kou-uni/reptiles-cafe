import SwiftUI
#if canImport(CoreMotion)
import CoreMotion
#endif

// ゲームの部品。調べたこと（docs/design/game-ui.md）から、AI っぽさを裏返す4つだけを持つ：
// ①数えるもの・名前は縁取りの極太字 ②押すものは下に厚みのある板 ③アイコンは色の板に白い縁のシール
// ④3匹は「札（カード）」という物にして、傾けると箔が光る

/// 縁取り＋下にずらした影の字。影もぼかさない（ぼかすと「ウェブ」に戻る）
struct GameText: View {
    var text: String
    var size: CGFloat
    var fill: Color = .white
    var stroke: Color = Palette.outline
    var width: CGFloat
    var drop: CGFloat
    var font: Font?

    init(_ text: String, size: CGFloat, fill: Color = .white, stroke: Color = Palette.outline,
         width: CGFloat? = nil, drop: CGFloat? = nil, font: Font? = nil) {
        self.text = text
        self.size = size
        self.fill = fill
        self.stroke = stroke
        self.width = width ?? max(2, size * 0.12)
        self.drop = drop ?? max(2, size * 0.1)
        self.font = font
    }

    var body: some View {
        let f = font ?? Fonts.name(size)
        let base = Text(text).font(f)
        ZStack {
            ForEach(0..<12, id: \.self) { i in
                let a = Double(i) / 12 * 2 * .pi
                base.foregroundStyle(stroke).offset(x: cos(a) * width, y: sin(a) * width)
            }
            base.foregroundStyle(fill)
        }
        .padding(width)
        .compositingGroup()
        .shadow(color: stroke, radius: 0, x: 0, y: drop)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }
}

/// 押すボタン。色の面の下に、同じ色を暗くした厚み。押すと厚みのぶん沈む
struct ChunkyStyle: ButtonStyle {
    var fill: Color
    var radius: CGFloat = 18
    var thick: CGFloat = 5
    var outline: Color? = nil
    var sound = true

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let t = min(thick, 3)   // 厚みは控えめに（2026-12-12 仕上げ：おもちゃに見せない）
        configuration.label
            .background {
                ZStack {
                    shape.fill(fill)
                    shape.fill(LinearGradient(colors: [.white.opacity(0.2), .white.opacity(0)], startPoint: .top, endPoint: .bottom))
                    shape.strokeBorder((outline ?? Palette.walnut).opacity(0.22), lineWidth: 1)
                    shape.inset(by: 1).stroke(LinearGradient(colors: [.white.opacity(0.75), .white.opacity(0)],
                                                              startPoint: .top, endPoint: .center), lineWidth: 1)
                }
            }
            .offset(y: pressed ? t : 0)
            .background {
                shape.fill(fill).brightness(-0.14).offset(y: t)
                    .shadow(color: Palette.walnut.opacity(pressed ? 0.1 : 0.24), radius: pressed ? 1.5 : 5, x: 0, y: pressed ? 1 : 3)
            }
            .padding(.bottom, t)
            .animation(pressed ? .spring(duration: 0.08) : .spring(duration: 0.32, bounce: 0.3), value: pressed)
            .onChange(of: pressed) { _, down in if down && sound { Sfx.play(.tap) } }
    }
}

/// シールのアイコン。色の角丸の板＋白い縁＋紺の細い外縁（3匹の絵の白い縁と同じ手）
struct Sticker: View {
    var system: String
    var color: Color
    var size: CGFloat = 40
    var asset: String? = nil

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
        ZStack {
            shape.fill(Palette.outline.opacity(0.9)).padding(-1.5).offset(y: size * 0.06)
            shape.fill(.white).padding(-1.5)
            shape.fill(color).padding(size * 0.07)
            shape.fill(LinearGradient(colors: [.white.opacity(0.35), .clear], startPoint: .top, endPoint: .center))
                .padding(size * 0.07)
            if let a = asset, let img = DrawnArt.named(a) {
                img.resizable().scaledToFit().padding(size * 0.2)
            } else {
                Image(systemName: system)
                    .font(.system(size: size * 0.42, weight: .heavy))
                    .foregroundStyle(.white)
                    .shadow(color: Palette.ink.opacity(0.35), radius: 0, x: 0, y: 1.5)
            }
        }
        .frame(width: size, height: size)
    }
}

/// 数を出す札：色のついたアイコンの区画＋太い数字
struct CounterPill: View {
    var system: String
    var color: Color
    var value: String
    var unit: String? = nil

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: system)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 28, height: 28)
                .background(Circle().fill(Palette.keyTop))
                .overlay(Circle().strokeBorder(Palette.walnut.opacity(0.14), lineWidth: 1))
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(value).font(Fonts.number(19)).foregroundStyle(Palette.ink)
                    .contentTransition(.numericText())
                if let u = unit { Text(u).font(Fonts.label(11)).foregroundStyle(Palette.inkSoft) }
            }
            .padding(.trailing, 10)
        }
        .padding(4)
        .glass(radius: 22)
    }
}

/// 星（札の格）。黄色に紺の縁
struct RarityStars: View {
    var count: Int
    var of: Int = 4
    var size: CGFloat = 18

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<of, id: \.self) { i in
                ZStack {
                    Image(systemName: "star.fill").font(.system(size: size + 4, weight: .black))
                        .foregroundStyle(Palette.outline)
                    Image(systemName: "star.fill").font(.system(size: size, weight: .black))
                        .foregroundStyle(i < count ? Palette.lamp : Palette.line)
                }
            }
        }
        .accessibilityLabel("星 \(count)")
    }
}

/// 虹の箔。傾きで色の帯がずれる
struct Foil: View {
    var tilt: CGSize
    var strength: Double = 1

    var body: some View {
        let shift = Angle.degrees(Double(tilt.width) * 6 + Double(tilt.height) * 4)
        AngularGradient(colors: [
            Color(hex: 0xFF9AD5), Color(hex: 0xFFE38A), Color(hex: 0x8AF0FF), Color(hex: 0xB9A6FF),
            Color(hex: 0x9CFFD9), Color(hex: 0xFF9AD5),
        ], center: .center, angle: shift)
        .opacity(0.7 + 0.3 * strength)
        .overlay {   // 銀の地の上に虹（common は銀が勝つ）
            LinearGradient(colors: [Color(hex: 0xEEF2F8), Color(hex: 0xBFC8D6), Color(hex: 0xF7F9FC)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .opacity(1 - strength)
        }
    }
}

/// 照り返し。傾けた方向へ白い光が流れる
struct Glare: View {
    var tilt: CGSize
    var body: some View {
        RadialGradient(colors: [.white.opacity(0.55), .white.opacity(0)], center: UnitPoint(x: 0.5 - tilt.width / 30, y: 0.3 - tilt.height / 30),
                       startRadius: 0, endRadius: 220)
            .blendMode(.overlay)
            .allowsHitTesting(false)
    }
}

/// うろこの地紋（爬虫類の札なので、地の模様はうろこ）。明るさの差は 6% 程度に抑える
struct ScalePattern: View {
    var color: Color = .white
    var opacity: Double = 0.12
    var cell: CGFloat = 22

    var body: some View {
        Canvas { ctx, size in
            let r = cell / 2
            var row = 0
            var y: CGFloat = -r
            while y < size.height + r {
                var x: CGFloat = row % 2 == 0 ? 0 : r
                while x < size.width + r {
                    var p = Path()
                    p.addArc(center: CGPoint(x: x, y: y), radius: r, startAngle: .degrees(20), endAngle: .degrees(160), clockwise: false)
                    ctx.stroke(p, with: .color(color.opacity(opacity)), lineWidth: 2)
                    x += cell
                }
                y += r * 0.9
                row += 1
            }
        }
        .allowsHitTesting(false)
    }
}

/// 端末の傾き（度）。実機は CoreMotion、シミュレータはゆっくり揺らす。
/// 舞台の板（PlateView）と3匹（ParallaxBox）が同じ値を読むので、なめらかにするのはここ1か所だけ
@Observable final class Tilt {
    var angle: CGSize = .zero
    #if canImport(CoreMotion)
    @ObservationIgnored private let mm = CMMotionManager()
    #endif
    @ObservationIgnored private var ref: (Double, Double)?
    @ObservationIgnored private var sim: Task<Void, Never>?

    func start() {
        #if targetEnvironment(simulator)
        guard sim == nil else { return }
        if let f = UserDefaults.standard.string(forKey: "tilt")?.split(separator: ",").compactMap({ Double($0) }), f.count == 2 {
            angle = CGSize(width: f[0], height: f[1])   // 試し撮り：-tilt 11,0（その傾きで止める）
            return
        }
        sim = Task { @MainActor in
            var t = 0.0
            while !Task.isCancelled {
                t += 0.03
                angle = CGSize(width: sin(t) * 7, height: cos(t * 0.8) * 4)
                try? await Task.sleep(for: .milliseconds(33))
            }
        }
        #elseif canImport(CoreMotion)
        guard mm.isDeviceMotionAvailable, !mm.isDeviceMotionActive else { return }
        mm.deviceMotionUpdateInterval = 1 / 60
        mm.startDeviceMotionUpdates(to: .main) { [weak self] m, _ in
            guard let self, let a = m?.attitude else { return }
            if self.ref == nil { self.ref = (a.roll, a.pitch) }
            let r = (a.roll - self.ref!.0) * 180 / .pi, p = (a.pitch - self.ref!.1) * 180 / .pi
            let clamp = { (v: Double) in max(-14, min(14, v)) }
            let target = CGSize(width: clamp(r) * 0.8, height: clamp(p) * 0.8)
            // 手の震えで板が細かく揺れないように、少しだけ遅らせて追う
            self.angle = CGSize(width: self.angle.width + (target.width - self.angle.width) * 0.3,
                                height: self.angle.height + (target.height - self.angle.height) * 0.3)
            // 持ち方が変わったら基準をゆっくり追う
            self.ref = (self.ref!.0 * 0.992 + a.roll * 0.008, self.ref!.1 * 0.992 + a.pitch * 0.008)
        }
        #endif
    }

    func stop() {
        #if targetEnvironment(simulator)
        sim?.cancel()
        sim = nil
        #elseif canImport(CoreMotion)
        mm.stopDeviceMotionUpdates()
        ref = nil
        #endif
    }
}

/// 記録したときに本人のまわりへ飛び散る小物。ごはん＝葉、すっきり＝星、ゆるい・たべない＝しずく、お祝い＝紙吹雪。
/// 線は焦げ茶、塗りはベタ（光のにじみは使わない）
struct Pop: View {
    var kind: Reaction?
    var trigger: Int
    var size: CGFloat
    @State private var start: Date?
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        TimelineView(.animation(paused: start == nil)) { tl in
            Canvas { ctx, sz in
                guard let s = start else { return }
                let e = tl.date.timeIntervalSince(s)
                guard e < 1.0 else { return }
                let c = CGPoint(x: sz.width / 2, y: sz.height * 0.5)
                for i in 0..<16 {
                    let a = Double(i) / 16 * 2 * .pi + Double(i % 3) * 0.25
                    let v = Double(size) * (0.5 + 0.35 * Double((i * 37) % 10) / 10)
                    let sz = Double(size)
                    let dx: Double = cos(a) * v * e
                    let lift: Double = sin(a) * v * e * 0.85
                    let fall: Double = sz * 0.9 * e * e - sz * 0.25 * e
                    let p = CGPoint(x: c.x + CGFloat(dx), y: c.y + CGFloat(lift + fall))
                    ctx.opacity = max(0, 1 - pow(e, 2))
                    var k = ctx
                    k.translateBy(x: p.x, y: p.y)
                    k.rotate(by: .radians(a + e * 7))
                    let r = size * (0.035 + 0.012 * CGFloat(i % 3))
                    piece(&k, i: i, r: r)
                }
            }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) {
            guard !still else { return }
            let now = Date.now
            start = now
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.05) { if start == now { start = nil } }
        }
    }

    private func piece(_ k: inout GraphicsContext, i: Int, r: CGFloat) {
        let line = Color(hex: 0x2B1A12)
        let path: Path
        let fill: Color
        switch kind {
        case .eat:
            var p = Path()
            p.move(to: CGPoint(x: -r * 1.4, y: 0))
            p.addQuadCurve(to: CGPoint(x: r * 1.4, y: 0), control: CGPoint(x: 0, y: -r * 1.2))
            p.addQuadCurve(to: CGPoint(x: -r * 1.4, y: 0), control: CGPoint(x: 0, y: r * 1.2))
            path = p; fill = i.isMultiple(of: 2) ? Color(hex: 0x6CC24A) : Color(hex: 0x9BDB6E)
        case .relief:
            var p = Path()
            for j in 0..<8 {
                let a = Double(j) * .pi / 4
                let rr = j.isMultiple(of: 2) ? r * 1.5 : r * 0.55
                let q = CGPoint(x: CGFloat(cos(a)) * rr, y: CGFloat(sin(a)) * rr)
                j == 0 ? p.move(to: q) : p.addLine(to: q)
            }
            p.closeSubpath()
            path = p; fill = i.isMultiple(of: 3) ? .white : Color(hex: 0xFFC233)
        case .unwell:
            var p = Path()
            p.move(to: CGPoint(x: 0, y: -r * 1.5))
            p.addQuadCurve(to: CGPoint(x: r, y: r * 0.3), control: CGPoint(x: r, y: -r * 0.3))
            p.addArc(center: CGPoint(x: 0, y: r * 0.3), radius: r, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
            p.addQuadCurve(to: CGPoint(x: 0, y: -r * 1.5), control: CGPoint(x: -r, y: -r * 0.3))
            path = p; fill = Color(hex: 0x62BCEB)
        default:
            path = Path(roundedRect: CGRect(x: -r, y: -r * 0.6, width: r * 2, height: r * 1.2), cornerRadius: 2)
            fill = [Color(hex: 0xE0603A), Color(hex: 0xFFC233), Color(hex: 0x5DBB3F), Color(hex: 0x3FA9E0), Color(hex: 0x7B4BC9)][i % 5]
        }
        k.fill(path, with: .color(fill))
        k.stroke(path, with: .color(line), style: StrokeStyle(lineWidth: 1.6, lineJoin: .round))
    }
}
