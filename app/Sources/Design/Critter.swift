import SwiftUI

/// 3匹のキャラクター。ツムツムのような丸いおもち形で、種ごとの特徴だけを足す。
/// 画像ファイルは使わず、ぜんぶ図形で描く（どの大きさでもにじまない。アイコンも同じ絵から作る）。
enum Species: String, CaseIterable, Identifiable {
    case bearded, leopard, crested
    var id: String { rawValue }

    var fallbackName: String {
        switch self {
        case .bearded: "とろび"
        case .leopard: "かすれ"
        case .crested: "おぼろ"
        }
    }

    var kind: String {
        switch self {
        case .bearded: "フトアゴ"
        case .leopard: "レオパ"
        case .crested: "クレス"
        }
    }

    var body: Color {
        switch self {
        case .bearded: Color(hex: 0xEC8B5E)   // 赤みのあるオレンジ（実物の写真から）
        case .leopard: Color(hex: 0xF4EFF4)   // うすいラベンダーがかった白
        case .crested: Color(hex: 0xF5E7C3)   // クリーム
        }
    }

    var shade: Color {
        switch self {
        case .bearded: Color(hex: 0xC9653F)
        case .leopard: Color(hex: 0xD8CFDC)
        case .crested: Color(hex: 0xC2A47C)   // 脇腹の茶色
        }
    }

    var belly: Color {
        switch self {
        case .bearded: Color(hex: 0xF7D2B5)
        case .leopard: Color(hex: 0xFFFFFF)
        case .crested: Color(hex: 0xFCF5E2)
        }
    }

    /// 背景に敷く薄い色（詳しい画面の地）
    var tint: Color {
        switch self {
        case .bearded: Color(hex: 0xFBE3D6)
        case .leopard: Color(hex: 0xF1EEF5)
        case .crested: Color(hex: 0xF8F0DA)
        }
    }

    var eye: CGFloat {
        switch self {
        case .bearded: 0.085
        case .leopard: 0.115
        case .crested: 0.11
        }
    }
}

enum Mood: Equatable {
    case comfy, sleepy, cold, hot, unknown
}

/// おもちの形：上は大きな丸、下は平ら
struct Mochi: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let w = r.width, h = r.height, br = h * 0.30
        p.move(to: CGPoint(x: r.minX + br, y: r.maxY))
        p.addLine(to: CGPoint(x: r.maxX - br, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.maxY - br), control: CGPoint(x: r.maxX, y: r.maxY))
        p.addCurve(to: CGPoint(x: r.midX, y: r.minY),
                   control1: CGPoint(x: r.maxX, y: r.minY + h * 0.16), control2: CGPoint(x: r.maxX - w * 0.20, y: r.minY))
        p.addCurve(to: CGPoint(x: r.minX, y: r.maxY - br),
                   control1: CGPoint(x: r.minX + w * 0.20, y: r.minY), control2: CGPoint(x: r.minX, y: r.minY + h * 0.16))
        p.addQuadCurve(to: CGPoint(x: r.minX + br, y: r.maxY), control: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// 先が下を向いた小さな三角（フトアゴのひげ・トゲ）
struct Spike: Shape {
    var down = true
    func path(in r: CGRect) -> Path {
        var p = Path()
        if down {
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
            p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        } else {
            p.move(to: CGPoint(x: r.minX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.midX, y: r.minY))
        }
        p.closeSubpath()
        return p
    }
}

/// 弧（閉じた目・口）
struct Arc: Shape {
    var up = false   // false ＝ ∪（にっこり・寝目）、true ＝ ∩
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: up ? r.maxY : r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: up ? r.maxY : r.minY),
                       control: CGPoint(x: r.midX, y: up ? r.minY - r.height * 0.6 : r.maxY + r.height * 0.6))
        return p
    }
}

/// 1匹ぶんの絵（止まった1コマ）。s は一辺の長さ。
struct CritterArt: View {
    var species: Species
    var mood: Mood = .comfy
    var blink = false
    var s: CGFloat = 120

    private func at(_ x: CGFloat, _ y: CGFloat) -> CGSize { CGSize(width: (x - 0.5) * s, height: (y - 0.5) * s) }

    var body: some View {
        ZStack {
            tail
            backFeatures
            Mochi().fill(species.body).frame(width: s * 0.86, height: s * 0.70).offset(at(0.5, 0.58))
            Ellipse().fill(species.belly).frame(width: s * 0.50, height: s * 0.28).offset(at(0.5, 0.77))
            if species == .leopard { spots }
            if species == .bearded { bands }
            if species == .crested { flanks }
            feet
            face
            moodMarks
        }
        .frame(width: s, height: s)
    }

    private var tail: some View {
        ZStack {
            Capsule().fill(species.shade).frame(width: s * 0.36, height: s * 0.15)
                .rotationEffect(.degrees(-28)).offset(at(0.86, 0.78))
            Circle().fill(species.shade).frame(width: s * 0.11).offset(at(0.99, 0.68))
        }
    }

    @ViewBuilder private var backFeatures: some View {
        switch species {
        case .bearded:   // 頭の横のトゲ
            ForEach(0..<3, id: \.self) { i in
                let y = 0.36 + CGFloat(i) * 0.08
                Spike(down: false).fill(species.shade).frame(width: s * 0.08, height: s * 0.07)
                    .rotationEffect(.degrees(-62)).offset(at(0.09 + CGFloat(i) * 0.005, y))
                Spike(down: false).fill(species.shade).frame(width: s * 0.08, height: s * 0.07)
                    .rotationEffect(.degrees(62)).offset(at(0.91 - CGFloat(i) * 0.005, y))
            }
        case .crested:   // 頭のふちのとさか（やわらかい丸の列）
            ForEach(0..<7, id: \.self) { i in
                let a = Double(i) / 6 * .pi
                Circle().fill(Color(hex: 0xEAD7A2)).frame(width: s * 0.075)
                    .offset(CGSize(width: -cos(a) * s * 0.36, height: -sin(a) * s * 0.20 + s * 0.02))
            }
        case .leopard:
            EmptyView()
        }
    }

    /// かすれは白地に、こげ茶の細かい斑点がびっしり（実物の写真から）
    private var spots: some View {
        let dots: [(CGFloat, CGFloat, CGFloat)] = [(0.30, 0.31, 0.05), (0.42, 0.26, 0.04), (0.55, 0.27, 0.045),
                                                   (0.67, 0.31, 0.05), (0.78, 0.40, 0.04), (0.22, 0.42, 0.04),
                                                   (0.36, 0.38, 0.03), (0.62, 0.38, 0.03), (0.84, 0.53, 0.035),
                                                   (0.16, 0.57, 0.035), (0.86, 0.66, 0.03), (0.15, 0.70, 0.03),
                                                   (0.49, 0.35, 0.025), (0.26, 0.33, 0.025)]
        return ZStack {
            ForEach(0..<dots.count, id: \.self) { i in
                Ellipse().fill(Color(hex: 0x4E3B36).opacity(0.82))
                    .frame(width: s * dots[i].2 * 1.2, height: s * dots[i].2).offset(at(dots[i].0, dots[i].1))
            }
            ForEach(0..<3, id: \.self) { i in   // しっぽの斑点
                Circle().fill(Color(hex: 0x4E3B36).opacity(0.75))
                    .frame(width: s * 0.03).offset(at(0.82 + CGFloat(i) * 0.06, 0.80 - CGFloat(i) * 0.04))
            }
        }
    }

    /// とろびは赤いオレンジに、背中を横切る濃い帯（実物の写真から）
    private var bands: some View {
        ForEach(0..<3, id: \.self) { i in
            Capsule().fill(Color(hex: 0x6E4434).opacity(0.38))
                .frame(width: s * (0.20 - CGFloat(abs(i - 1)) * 0.03), height: s * 0.035)
                .offset(at(0.30 + CGFloat(i) * 0.20, 0.30 + CGFloat(abs(i - 1)) * 0.025))
        }
    }

    /// おぼろはクリームの背中と、茶色い脇腹（実物の写真から）
    private var flanks: some View {
        ForEach([0.17, 0.83], id: \.self) { x in
            Ellipse().fill(species.shade.opacity(0.55))
                .frame(width: s * 0.16, height: s * 0.30).offset(at(x, 0.64))
        }
    }

    private var feet: some View {
        ZStack {
            Capsule().fill(species.shade).frame(width: s * 0.17, height: s * 0.09).offset(at(0.31, 0.925))
            Capsule().fill(species.shade).frame(width: s * 0.17, height: s * 0.09).offset(at(0.69, 0.925))
        }
    }

    @ViewBuilder private var face: some View {
        let eyeY: CGFloat = species == .bearded ? 0.50 : 0.49
        let ex: CGFloat = species == .bearded ? 0.15 : 0.16
        ForEach([0.5 - ex, 0.5 + ex], id: \.self) { x in
            eye.offset(at(x, eyeY))
        }
        if species == .crested {   // まつげのようなとさか
            ForEach([0.5 - ex, 0.5 + ex], id: \.self) { x in
                let side: CGFloat = x < 0.5 ? -1 : 1
                ForEach(0..<3, id: \.self) { k in
                    Spike(down: false).fill(Color(hex: 0xE2C98E))
                        .frame(width: s * 0.035, height: s * 0.06)
                        .rotationEffect(.degrees(Double(side) * (10 + Double(k) * 22)))
                        .offset(at(x + side * (CGFloat(k) * 0.03 - 0.01), eyeY - species.eye * 0.75 - 0.02))
                }
            }
        }
        // ほっぺ
        let cheek = mood == .cold ? Palette.chill : Palette.blush
        ForEach([0.25, 0.75], id: \.self) { x in
            Ellipse().fill(cheek.opacity(mood == .hot ? 0.85 : 0.6))
                .frame(width: s * 0.12, height: s * 0.065).offset(at(x, eyeY + 0.10))
        }
        mouth.offset(at(0.5, eyeY + 0.10))
        if species == .bearded {   // あごひげ
            HStack(spacing: s * 0.004) {
                ForEach(0..<6, id: \.self) { _ in
                    Spike().fill(Color(hex: 0xC9653F)).frame(width: s * 0.05, height: s * 0.055)
                }
            }
            .offset(at(0.5, eyeY + 0.185))
        }
    }

    @ViewBuilder private var eye: some View {
        let d = s * species.eye
        if mood == .sleepy || blink {
            Arc().stroke(Palette.ink, style: StrokeStyle(lineWidth: s * 0.022, lineCap: .round))
                .frame(width: d * 0.95, height: d * 0.32)
        } else if mood == .cold {   // ぎゅっとつむる「＞＜」
            Arc(up: true).stroke(Palette.ink, style: StrokeStyle(lineWidth: s * 0.022, lineCap: .round))
                .frame(width: d * 0.9, height: d * 0.32)
        } else if mood == .unknown {
            Circle().fill(Palette.ink).frame(width: d * 0.42)
        } else {
            ZStack {
                Ellipse().fill(Palette.ink).frame(width: d, height: d * 1.08)
                Circle().fill(.white).frame(width: d * 0.36).offset(x: d * 0.17, y: -d * 0.2)
                Circle().fill(.white.opacity(0.8)).frame(width: d * 0.14).offset(x: -d * 0.18, y: d * 0.2)
            }
        }
    }

    @ViewBuilder private var mouth: some View {
        let w = s * (species == .leopard ? 0.11 : 0.07)
        if species == .leopard && mood != .cold {   // レオパはいつも笑っている「ω」
            HStack(spacing: 0) {
                Arc().stroke(Palette.ink, style: StrokeStyle(lineWidth: s * 0.016, lineCap: .round))
                    .frame(width: w / 2, height: s * 0.02)
                Arc().stroke(Palette.ink, style: StrokeStyle(lineWidth: s * 0.016, lineCap: .round))
                    .frame(width: w / 2, height: s * 0.02)
            }
        } else if mood == .cold || mood == .unknown {
            Capsule().fill(Palette.ink).frame(width: w * 0.55, height: s * 0.016)
        } else {
            Arc().stroke(Palette.ink, style: StrokeStyle(lineWidth: s * 0.016, lineCap: .round))
                .frame(width: w, height: s * 0.025)
        }
    }

    @ViewBuilder private var moodMarks: some View {
        switch mood {
        case .hot:   // 汗
            Teardrop().fill(Palette.chill).frame(width: s * 0.07, height: s * 0.10).offset(at(0.84, 0.30))
        case .cold:  // ぷるぷる
            ForEach([0.02, 0.98], id: \.self) { x in
                VStack(spacing: s * 0.03) {
                    Capsule().fill(Palette.chill).frame(width: s * 0.022, height: s * 0.07)
                    Capsule().fill(Palette.chill).frame(width: s * 0.022, height: s * 0.05)
                }
                .offset(at(x, 0.55))
            }
        case .sleepy:
            HStack(alignment: .bottom, spacing: s * 0.01) {
                Text("z").font(.system(size: s * 0.09, weight: .heavy, design: .rounded))
                Text("z").font(.system(size: s * 0.13, weight: .heavy, design: .rounded))
            }
            .foregroundStyle(Palette.inkSoft.opacity(0.7)).offset(at(0.86, 0.18))
        case .unknown:
            Text("?").font(.system(size: s * 0.16, weight: .heavy, design: .rounded))
                .foregroundStyle(Palette.inkSoft).offset(at(0.86, 0.20))
        case .comfy:
            EmptyView()
        }
    }
}

struct Teardrop: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addCurve(to: CGPoint(x: r.midX, y: r.maxY), control1: CGPoint(x: r.maxX * 1.05, y: r.midY),
                   control2: CGPoint(x: r.maxX, y: r.maxY))
        p.addCurve(to: CGPoint(x: r.midX, y: r.minY), control1: CGPoint(x: r.minX, y: r.maxY),
                   control2: CGPoint(x: r.minX - r.width * 0.05, y: r.midY))
        return p
    }
}

/// 動く1匹：ゆっくり息をして、ときどきまばたきする
struct Critter: View {
    var species: Species
    var mood: Mood = .comfy
    var size: CGFloat = 120

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let offset = Double(Species.allCases.firstIndex(of: species) ?? 0) * 1.3
            let period = mood == .sleepy ? 4.2 : 2.6
            let breathe = sin((t + offset) * 2 * .pi / period)
            let blink = mood != .sleepy && (t + offset).truncatingRemainder(dividingBy: 4.7) < 0.14
            let shiver = mood == .cold ? sin(t * 40) * size * 0.008 : 0
            CritterArt(species: species, mood: mood, blink: blink, s: size)
                .scaleEffect(x: 1 - breathe * 0.012, y: 1 + breathe * 0.025, anchor: .bottom)
                .offset(x: shiver)
        }
        .frame(width: size, height: size)
        .accessibilityLabel(Text(species.fallbackName))
    }
}

#Preview {
    VStack {
        HStack { ForEach(Species.allCases) { Critter(species: $0) } }
        HStack { ForEach(Species.allCases) { Critter(species: $0, mood: .sleepy) } }
        HStack { Critter(species: .bearded, mood: .cold); Critter(species: .leopard, mood: .hot); Critter(species: .crested, mood: .unknown) }
    }
    .padding().background(Palette.sky)
}
