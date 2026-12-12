import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// 3匹のキャラクター。丸いおもち形に、名前のもとになった気配を1つずつ足す（2026-12-12 本人）。
/// とろび＝赤いのにビビッドではない、背中に青が散る「とろ火」。かすれ＝真っ黒な目と、墨がかすれたような斑点。
/// おぼろ＝ホワイトリリーの白地に、おぼろげな模様。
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
        case .bearded: Color(hex: 0xD27B64)   // とろ火の赤（くすませる）
        case .leopard: Color(hex: 0xF6F4F6)   // 和紙の白（ほんのりラベンダー）
        case .crested: Color(hex: 0xFCFAF5)   // 白百合
        }
    }

    var shade: Color {
        switch self {
        case .bearded: Color(hex: 0xA95A4A)
        case .leopard: Color(hex: 0xCFC9D3)
        case .crested: Color(hex: 0xDCD3C2)
        }
    }

    var belly: Color {
        switch self {
        case .bearded: Color(hex: 0xF2D5C6)
        case .leopard: Color(hex: 0xFFFFFF)
        case .crested: Color(hex: 0xFFFEFA)
        }
    }

    /// 背景に敷く薄い色（詳しい画面の地）
    var tint: Color {
        switch self {
        case .bearded: Color(hex: 0xF4E2DA)
        case .leopard: Color(hex: 0xEDEBEF)
        case .crested: Color(hex: 0xF2F0E8)
        }
    }

    /// 名前のもとになった気配（判子の一字と、ひとこと）
    var seal: String {
        switch self {
        case .bearded: "火"
        case .leopard: "墨"
        case .crested: "朧"
        }
    }

    var essence: String {
        switch self {
        case .bearded: "とろ火"
        case .leopard: "墨のかすれ"
        case .crested: "朧"
        }
    }

    /// 判子の色
    var accent: Color {
        switch self {
        case .bearded: Palette.ember
        case .leopard: Palette.sumi
        case .crested: Palette.haze
        }
    }

    /// 札の地（上→下）。3匹それぞれ彩度の高い1色
    var cardColors: [Color] {
        switch self {
        case .bearded: [Color(hex: 0xF7A35C), Color(hex: 0xC9502E)]
        case .leopard: [Color(hex: 0x9E74D9), Color(hex: 0x5E3A9E)]
        case .crested: [Color(hex: 0x3CC0A0), Color(hex: 0x137F6E)]
        }
    }

    /// 図鑑の番号
    var number: Int { switch self { case .bearded: 1; case .leopard: 2; case .crested: 3 } }

    var eye: CGFloat {
        switch self {
        case .bearded: 0.085
        case .leopard: 0.13    // 真っ黒で大きな目が、かすれの魅力
        case .crested: 0.11
        }
    }
}

enum Mood: String, Equatable {
    case comfy, sleepy, cold, hot, unknown
}

/// Grok で描いた絵（Assets の critter-<種>-<気分>）。無ければ nil で、図形の絵に戻る。
/// 夜は同じ名前の dark 版（記号を月の色にしたもの）が自動で出る。
enum DrawnArt {
    static func name(_ species: Species, _ mood: Mood) -> String { "critter-\(species.rawValue)-\(mood.rawValue)" }
    static func image(_ species: Species, _ mood: Mood) -> Image? { named(name(species, mood)) }

    /// 記録の顔。その子の絵が無ければ nil（呼ぶ側が気分の絵に戻す）
    static func image(_ species: Species, _ r: Reaction) -> Image? {
        named("critter-\(species.rawValue)-\(r.rawValue)")
    }

    static func named(_ n: String) -> Image? {
        #if canImport(UIKit)
        return UIImage(named: n) == nil ? nil : Image(n)
        #else
        return nil
        #endif
    }
}

/// 記録した直後の顔（Grok の「記録の顔シート」）。絵が無い子は fallback の気分で出す
enum Reaction: String, CaseIterable {
    case eat, relief, unwell, cheer
    var fallback: Mood {
        switch self {
        case .eat, .relief, .cheer: .comfy
        case .unwell: .sleepy
        }
    }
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
            Mochi().fill(species.body)
                .overlay(Mochi().stroke(species.shade.opacity(0.9), lineWidth: s * 0.012))   // 白い子が和紙に溶けないよう、ふちだけ引く
                .frame(width: s * 0.86, height: s * 0.70).offset(at(0.5, 0.58))
            Ellipse().fill(species.belly).frame(width: s * 0.50, height: s * 0.28).offset(at(0.5, 0.77))
            if species == .leopard { spots }
            if species == .bearded { flecks }
            if species == .crested { haze }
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
                Circle().fill(Color(hex: 0xEFE6BC)).frame(width: s * 0.075)
                    .offset(CGSize(width: -cos(a) * s * 0.36, height: -sin(a) * s * 0.20 + s * 0.02))
            }
        case .leopard:
            EmptyView()
        }
    }

    /// かすれ：墨の斑点。濃い点のあとに、筆がかすれたような薄い点が尾を引く
    private var spots: some View {
        let dots: [(CGFloat, CGFloat, CGFloat, Double)] = [
            (0.30, 0.31, 0.050, 20), (0.43, 0.26, 0.042, -10), (0.56, 0.27, 0.046, 30), (0.68, 0.31, 0.050, -25),
            (0.78, 0.41, 0.040, 40), (0.21, 0.43, 0.042, -35), (0.37, 0.38, 0.030, 15), (0.62, 0.38, 0.032, -15),
            (0.85, 0.54, 0.036, 55), (0.15, 0.58, 0.036, -50), (0.86, 0.67, 0.030, 60), (0.14, 0.71, 0.030, -60),
            (0.50, 0.35, 0.026, 0)]
        return ZStack {
            ForEach(0..<dots.count, id: \.self) { i in
                let (x, y, r, deg) = dots[i]
                ZStack {
                    Ellipse().fill(Palette.sumi.opacity(0.92)).frame(width: s * r * 1.25, height: s * r)
                    Ellipse().fill(Palette.sumi.opacity(0.45)).frame(width: s * r * 0.7, height: s * r * 0.45)
                        .offset(x: s * r * 0.95)
                    Ellipse().fill(Palette.sumi.opacity(0.22)).frame(width: s * r * 0.45, height: s * r * 0.28)
                        .offset(x: s * r * 1.55)
                }
                .rotationEffect(.degrees(deg))
                .offset(at(x, y))
            }
            ForEach(0..<3, id: \.self) { i in   // しっぽの斑点
                Circle().fill(Palette.sumi.opacity(0.85 - Double(i) * 0.2))
                    .frame(width: s * 0.03).offset(at(0.82 + CGFloat(i) * 0.06, 0.80 - CGFloat(i) * 0.04))
            }
        }
    }

    /// とろび：背中に散る青（とろ火の根元の青）
    private var flecks: some View {
        let pts: [(CGFloat, CGFloat, CGFloat)] = [(0.28, 0.33, 0.034), (0.40, 0.27, 0.028), (0.55, 0.29, 0.036),
                                                  (0.69, 0.33, 0.030), (0.34, 0.40, 0.022), (0.62, 0.41, 0.024),
                                                  (0.78, 0.45, 0.026), (0.48, 0.36, 0.018)]
        return ForEach(0..<pts.count, id: \.self) { i in
            Capsule().fill(Palette.flame.opacity(0.9))
                .frame(width: s * pts[i].2 * 1.6, height: s * pts[i].2)
                .rotationEffect(.degrees(Double(i % 3) * 25 - 25))
                .offset(at(pts[i].0, pts[i].1))
        }
    }

    /// おぼろ：白地に、輪郭のはっきりしない模様（ぼかして置く）
    private var haze: some View {
        let pts: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [(0.19, 0.60, 0.15, 0.26), (0.81, 0.60, 0.15, 0.26),
                                                           (0.36, 0.30, 0.12, 0.08), (0.64, 0.30, 0.12, 0.08),
                                                           (0.50, 0.25, 0.10, 0.06)]
        return ForEach(0..<pts.count, id: \.self) { i in
            Ellipse().fill(Color(hex: 0xC9BCA3).opacity(i < 2 ? 0.55 : 0.35))
                .frame(width: s * pts[i].2, height: s * pts[i].3)
                .blur(radius: s * 0.022)
                .offset(at(pts[i].0, pts[i].1))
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
                    Spike(down: false).fill(Color(hex: 0xE0CF92))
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
                    Spike().fill(species.shade).frame(width: s * 0.05, height: s * 0.055)
                }
            }
            .offset(at(0.5, eyeY + 0.185))
        }
    }

    @ViewBuilder private var eye: some View {
        let d = s * species.eye
        if mood == .sleepy || blink {
            Arc().stroke(Palette.sumi, style: StrokeStyle(lineWidth: s * 0.022, lineCap: .round))
                .frame(width: d * 0.95, height: d * 0.32)
        } else if mood == .cold {   // ぎゅっとつむる「＞＜」
            Arc(up: true).stroke(Palette.sumi, style: StrokeStyle(lineWidth: s * 0.022, lineCap: .round))
                .frame(width: d * 0.9, height: d * 0.32)
        } else if mood == .unknown {
            Circle().fill(Palette.sumi).frame(width: d * 0.42)
        } else {
            if species == .leopard {   // 真っ黒な目。光はほんの少しだけ
                ZStack {
                    Ellipse().fill(Palette.sumi).frame(width: d, height: d * 1.05)
                    Circle().fill(.white.opacity(0.32)).frame(width: d * 0.16).offset(x: d * 0.2, y: -d * 0.24)
                }
            } else {
                ZStack {
                    Ellipse().fill(Palette.sumi).frame(width: d, height: d * 1.08)
                    Circle().fill(.white).frame(width: d * 0.36).offset(x: d * 0.17, y: -d * 0.2)
                    Circle().fill(.white.opacity(0.8)).frame(width: d * 0.14).offset(x: -d * 0.18, y: d * 0.2)
                }
            }
        }
    }

    @ViewBuilder private var mouth: some View {
        let w = s * (species == .leopard ? 0.11 : 0.07)
        if species == .leopard && mood != .cold {   // レオパはいつも笑っている「ω」
            HStack(spacing: 0) {
                Arc().stroke(Palette.sumi, style: StrokeStyle(lineWidth: s * 0.016, lineCap: .round))
                    .frame(width: w / 2, height: s * 0.02)
                Arc().stroke(Palette.sumi, style: StrokeStyle(lineWidth: s * 0.016, lineCap: .round))
                    .frame(width: w / 2, height: s * 0.02)
            }
        } else if mood == .cold || mood == .unknown {
            Capsule().fill(Palette.sumi).frame(width: w * 0.55, height: s * 0.016)
        } else {
            Arc().stroke(Palette.sumi, style: StrokeStyle(lineWidth: s * 0.016, lineCap: .round))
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
    var reaction: Reaction? = nil
    var idle = true            // ときどき小さく跳ねる・首をかしげる（起きているときだけ）
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: still)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let offset = Double(Species.allCases.firstIndex(of: species) ?? 0) * 1.3
            let period = mood == .sleepy ? 4.2 : 2.6
            let breathe = sin((t + offset) * 2 * .pi / period)
            let blink = mood != .sleepy && (t + offset).truncatingRemainder(dividingBy: 4.7) < 0.14
            let shiver = mood == .cold ? sin(t * 40) * size * 0.008 : 0
            // 子ごとに違う間（9〜13秒）で、0.5秒だけ ぴょこっと跳ねて少し首をかしげる
            let cycle = (t + offset * 3.7).truncatingRemainder(dividingBy: 9 + offset * 1.5)
            let awake = idle && reaction == nil && mood != .sleepy && mood != .cold
            let hop = awake && cycle < 0.5 ? sin(cycle / 0.5 * .pi) : 0
            Group {
                if let r = reaction, let art = DrawnArt.image(species, r) {
                    art.resizable().interpolation(.high).scaledToFit()
                } else if let art = DrawnArt.image(species, reaction?.fallback ?? mood) {
                    art.resizable().interpolation(.high).scaledToFit()
                } else {
                    CritterArt(species: species, mood: reaction?.fallback ?? mood, blink: blink, s: size)
                }
            }
                .scaleEffect(x: 1 - breathe * 0.012, y: 1 + breathe * 0.025, anchor: .bottom)
                .rotationEffect(.degrees(hop * (offset > 1 ? -4 : 4)), anchor: .bottom)
                .offset(x: shiver, y: -hop * size * 0.06)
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
