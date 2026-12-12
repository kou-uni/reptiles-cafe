import SwiftUI

/// 1匹の札（カード）。色の額縁に、その子のすみかの窓。本人は窓から身を乗り出して、頭が額の上に飛び出す。
/// 名前は窓の下の帯（リボン）。傾けると、奥のすみかは少し、本人は大きく動く（飛び出して見える）。
/// 虹色の箔はやめた（AI の画面の型）。額は1色＋内側の明るい縁＋四隅の鋲
struct CritterCard: View {
    var animal: Animal
    var mood: Mood
    var reaction: Reaction?
    var tilt: CGSize
    var width: CGFloat = 262
    var hop = 0

    var body: some View {
        let sp = animal.kind
        let h = width * 1.34
        let r = width * 0.08
        let winH = h * 0.70
        let frame = RoundedRectangle(cornerRadius: r, style: .continuous)
        let win = RoundedRectangle(cornerRadius: r * 0.55, style: .continuous)
        ZStack(alignment: .top) {
            // 額縁
            frame.fill(Palette.outline).offset(y: 7)
            frame.fill(sp.cardColors[1])
            frame.strokeBorder(sp.cardColors[0], lineWidth: 4).padding(5)
            frame.strokeBorder(Palette.outline, lineWidth: 3)
            rivets(r: r)
            // すみかの窓
            HabitatScene(species: sp, tilt: tilt)
                .frame(width: width - pad * 2, height: winH)
                .clipShape(win)
                .overlay(Glare(tilt: tilt).clipShape(win).opacity(0.5))
                .overlay(win.strokeBorder(Palette.outline, lineWidth: 3))
                .padding(.top, pad)
            // 本人：窓から飛び出す
            // 絵の枠は札より大きく、足元を窓の下（帯の裏）に置く → 頭と手が額の上・横へはみ出す
            // 並べ方の幅を札の幅に保つため、枠は札の幅のまま、絵は下端を軸に拡大する
            hero(sp)
                .frame(width: width * 0.96, height: width * 0.96)
                .scaleEffect(heroArt(sp) != nil ? 1.08 : 1.3, anchor: .bottom)
                .offset(x: -tilt.width * 1.8, y: pad + winH * 0.97 - width * 0.96 - width * 0.08 + tilt.height * 1.0)
                .allowsHitTesting(false)
            // 名前の帯と今日のこと
            VStack(spacing: width * 0.03) {
                ribbon(sp)
                HStack(spacing: 6) {
                    StatChip(system: "leaf.fill", color: Palette.go, text: feedText)
                    StatChip(system: "sparkles", color: Palette.lamp, text: poopText)
                }
                .padding(.horizontal, pad)
                footer(sp)
            }
            .padding(.top, pad + winH - width * 0.075)
            ElementBadge(species: sp, size: width * 0.17)
                .frame(maxWidth: .infinity, alignment: .leading)
                .offset(x: -width * 0.04, y: -width * 0.045)
        }
        .frame(width: width, height: h, alignment: .top)
        .rotation3DEffect(.degrees(Double(tilt.width)), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
        .rotation3DEffect(.degrees(Double(-tilt.height)), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(animal.name)の札。\(feedText)。\(poopText)")
    }

    /// 本人。ふだんの顔は Grok の飛び出す絵（hero-<種>）があればそれ。記録の反応・温度の顔は気分の絵。
    /// 焦げ茶の縁を4方向の影で付ける（ゲームの立ち絵の縁取り）。記録すると、しゃがんで→手前に跳ねる
    private func hero(_ sp: Species) -> some View {
        ZStack {
            Ellipse().fill(Palette.outline.opacity(0.28))
                .frame(width: width * 0.46, height: width * 0.06)
                .offset(y: width * 0.4)
            Group {
                if let ui = heroArt(sp) {
                    Image(uiImage: ui).resizable().scaledToFit()
                } else {
                    Critter(species: sp, mood: mood, size: width * 0.86, reaction: reaction)
                }
            }
            .compositingGroup()
            .shadow(color: Palette.outline, radius: 0, x: 1.8, y: 0)
            .shadow(color: Palette.outline, radius: 0, x: -1.8, y: 0)
            .shadow(color: Palette.outline, radius: 0, x: 0, y: 1.8)
            .shadow(color: Palette.outline, radius: 0, x: 0, y: -1.8)
            .keyframeAnimator(initialValue: CardHop(), trigger: hop) { v, k in
                v.scaleEffect(x: k.sx, y: k.sy, anchor: .bottom)
                    .rotationEffect(.degrees(k.r), anchor: .bottom)
                    .offset(y: k.y)
            } keyframes: { _ in
                KeyframeTrack(\.y) {
                    LinearKeyframe(0, duration: 0.09)
                    SpringKeyframe(-width * 0.26, duration: 0.22, spring: .snappy)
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
            Pop(kind: reaction, trigger: hop, size: width * 0.9)
        }
    }

    /// Grok の決めポーズ（余白を詰めた切り抜き）。記録の反応でも同じ絵のまま跳ねさせる（古い絵柄と混ぜない）。
    /// 寒い・暑いの顔は、新しい絵柄の気分の表が届くまで気分の絵
    private func heroArt(_ sp: Species) -> UIImage? {
        guard mood == .comfy || reaction != nil else { return nil }
        return UIImage(named: "hero-\(sp.rawValue)")
    }

    private func ribbon(_ sp: Species) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(animal.name).font(Fonts.name(width * 0.098)).foregroundStyle(Color(hex: 0x2B1A12))
                .padding(Fonts.trim(width * 0.098))
            Text(sp.kind).font(Fonts.label(width * 0.044)).foregroundStyle(Color(hex: 0x8A6A52))
        }
        .frame(width: width * 0.84, height: width * 0.16)
        .background {
            ZStack {
                Ribbon().fill(Palette.outline).offset(y: 4)
                Ribbon().fill(Palette.cream)
                Ribbon().stroke(Palette.outline, style: StrokeStyle(lineWidth: 3, lineJoin: .round))
            }
            .frame(width: width * 0.96)
        }
    }

    /// 札の下端：図鑑番号と、すみかの名前（カードゲームの下段の小さな文字）
    private func footer(_ sp: Species) -> some View {
        HStack {
            Text(String(format: "No.%03d", sp.number))
            Spacer(minLength: 0)
            Text(sp.habitatName)
        }
        .font(Fonts.label(width * 0.036))
        .foregroundStyle(Palette.cream.opacity(0.9))
        .padding(.horizontal, pad * 1.4)
    }

    private var pad: CGFloat { width * 0.06 }

    private func rivets(r: CGFloat) -> some View {
        let d = width * 0.032
        let inset = width * 0.022
        return ZStack {
            ForEach(0..<4, id: \.self) { i in
                Circle().fill(Color(hex: 0xF4C152))
                    .overlay(Circle().strokeBorder(Palette.outline, lineWidth: 1.5))
                    .overlay(Circle().fill(.white.opacity(0.8)).frame(width: d * 0.3, height: d * 0.3).offset(x: -d * 0.15, y: -d * 0.15))
                    .frame(width: d, height: d)
                    .frame(maxWidth: .infinity, maxHeight: .infinity,
                           alignment: [Alignment.topLeading, .topTrailing, .bottomLeading, .bottomTrailing][i])
                    .padding(inset)
            }
        }
        .frame(width: width, height: width * 1.34)
        .opacity(1)
    }

    private var feedText: String {
        guard let f = animal.lastFeed else { return "ごはん ー" }
        return "ごはん \(f.dayLabel)"
    }

    private var poopText: String {
        let n = animal.streak ?? 0
        return n > 0 ? "ふつう \(n)回" : "うんち ー"
    }
}

struct CardHop { var y: CGFloat = 0; var sx: CGFloat = 1; var sy: CGFloat = 1; var r: Double = 0 }

/// 名前の帯。両端が切り込みのリボン
struct Ribbon: Shape {
    func path(in r: CGRect) -> Path {
        let n = r.height * 0.32
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - n, y: r.midY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + n, y: r.midY))
        p.closeSubpath()
        return p
    }
}

extension RarityStars {
    /// 格：ふつうのうんちの連続 3・5・10・20 で星が1つずつ増える
    static func tier(_ streak: Int) -> Int { [3, 5, 10, 20].filter { streak >= $0 }.count }
}

/// 属性の札：火・墨・朧。丸い色の板に白い縁取りの字
struct ElementBadge: View {
    var species: Species
    var size: CGFloat = 28
    var body: some View {
        ZStack {
            Circle().fill(Palette.outline).offset(y: size * 0.06)
            Circle().fill(species.cardColors[0])
            Circle().strokeBorder(Palette.outline, lineWidth: 2)
            Circle().strokeBorder(Palette.cream.opacity(0.85), lineWidth: 2).padding(4)
            GameText(species.seal, size: size * 0.5, width: size * 0.06, drop: size * 0.04)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// 札の下の小さな事実
struct StatChip: View {
    var system: String
    var color: Color
    var text: String
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: system).font(.system(size: 11, weight: .heavy)).foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(color, in: Circle())
                .overlay(Circle().strokeBorder(Palette.outline, lineWidth: 1.5))
            Text(text).font(Fonts.label(12)).foregroundStyle(Color(hex: 0x2B1A12))
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .padding(.leading, 3).padding(.trailing, 9).padding(.vertical, 3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.cream, in: Capsule())
        .overlay(Capsule().strokeBorder(Palette.outline, lineWidth: 2))
    }
}

extension Species {
    /// 札の下端に出す、すみかの名前
    var habitatName: String {
        switch self {
        case .bearded: "ひなたの岩場"
        case .leopard: "夜の砂岩"
        case .crested: "森の枝"
        }
    }
}
