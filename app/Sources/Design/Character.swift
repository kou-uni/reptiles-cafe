import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

// キャラを前に出すための小物：ひとこと・吹き出し・お祝いの粒・アイコン・ズームの遷移。
// 調べたこと（docs/design/research.md）：触れたらすぐ返す／一人称で状態に合ったひとこと／
// 責めない（途切れたら「また きょうから」）／お祝いは短く、すぐ閉じられる

/// その子のひとこと。性格は名前の気配から：とろび＝とろ火（おっとり）、かすれ＝墨（静か・少しクール）、
/// おぼろ＝朧（ふわふわ）。昼夜はその子の暮らし方で（フトアゴは昼、レオパとクレスは夜に起きる）
enum Speech {
    static func line(_ sp: Species, mood: Mood, status: Status, fedToday: Bool, streak: Int, seed: Int) -> String {
        let pool: [String]
        switch status {
        case .ok, .loading:
            if fedToday && seed % 3 == 0 { pool = fed[sp]! }
            else if streak >= 3 && seed % 3 == 1 { pool = good[sp]! }
            else { pool = (mood == .sleepy ? sleepy : awake)[sp]! }
        case .cold: pool = cold[sp]!
        case .hot: pool = hot[sp]!
        default: pool = lost[sp]!
        }
        return pool[abs(seed) % pool.count]
    }

    static func petted(_ sp: Species, _ n: Int) -> String { pet[sp]![abs(n) % pet[sp]!.count] }

    static func reacted(_ sp: Species, _ r: Reaction, refused: Bool = false) -> String {
        if refused { return refuse[sp]! }
        switch r {
        case .eat: return eat[sp]!
        case .relief: return relief[sp]!
        case .unwell: return unwell[sp]!
        case .cheer: return good[sp]![0]
        }
    }

    private static let awake: [Species: [String]] = [
        .bearded: ["ぬくぬく〜", "ひなたぼっこ さいこう", "きょうも とろとろ〜", "あったかいね"],
        .leopard: ["…夜は わたしの時間", "…ふふ。いい夜", "しずかで すき"],
        .crested: ["おつきさま きれい", "ふわふわ おさんぽ", "よるの もや、すき"],
    ]
    private static let sleepy: [Species: [String]] = [
        .bearded: ["むにゃ… おやすみ", "すやぁ…", "あしたも ひなた…"],
        .leopard: ["…すぅ（おひるね中）", "昼は ねむいの…"],
        .crested: ["ふわぁ… ねむねむ", "ゆめの なか…"],
    ]
    private static let cold: [Species: [String]] = [
        .bearded: ["ちょっと さむい…", "ほっぺが ひんやり"],
        .leopard: ["…さむ", "しっぽに 力が はいらない"],
        .crested: ["ひんやり…", "もやが つめたい"],
    ]
    private static let hot: [Species: [String]] = [
        .bearded: ["あつ〜い…", "ひかげ どこ〜"],
        .leopard: ["…あつい", "すこし ぐったり"],
        .crested: ["とけちゃう〜", "ふわふわが しおしお"],
    ]
    private static let lost: [Species: [String]] = [
        .bearded: ["ここに いるよ〜"], .leopard: ["…ちゃんと いるよ"], .crested: ["ふわっと まってるね"],
    ]
    private static let fed: [Species: [String]] = [
        .bearded: ["おなか いっぱい〜"], .leopard: ["…ごちそうさま"], .crested: ["あまくて おいしかった"],
    ]
    private static let good: [Species: [String]] = [
        .bearded: ["おなか 絶好調！"], .leopard: ["…おなか、いい感じ"], .crested: ["おなか ふわっと げんき"],
    ]
    private static let pet: [Species: [String]] = [
        .bearded: ["えへへ", "もっと なでて〜", "くすぐったい〜"],
        .leopard: ["…なに？", "…べつに、いいけど", "…ふふ"],
        .crested: ["ふわっ", "うふふ", "もっと〜"],
    ]
    private static let eat: [Species: String] = [.bearded: "もぐもぐ… おいしい〜", .leopard: "…もぐ。わるくない", .crested: "ぺろぺろ… あまい"]
    private static let relief: [Species: String] = [.bearded: "すっきり〜！", .leopard: "…すっきり", .crested: "すっきり ふわっ"]
    private static let unwell: [Species: String] = [.bearded: "おなか ちょっと へん…", .leopard: "…ちょっと 不調", .crested: "おなか ゆるゆる…"]
    private static let refuse: [Species: String] = [.bearded: "いまは いいや〜", .leopard: "…きょうは いらない", .crested: "あとで たべる…"]
}

/// 吹き出し（しっぽは下）。字は丸ゴシック。tailX でしっぽを左右にずらす（札を画面に収めても、口を指したままにする）
struct Bubble: View {
    var text: String
    var size: CGFloat = 11
    var tailX: CGFloat = 0

    var body: some View {
        Text(text)
            .font(Fonts.button(size))
            .foregroundStyle(Color(hex: 0x22314F))
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, size * 0.9).padding(.vertical, size * 0.5)
            .background {   // 白い吹き出し＋紺の縁＋下に厚み（ゲームの台詞の札）
                let shape = RoundedRectangle(cornerRadius: size * 1.1, style: .continuous)
                ZStack {
                    shape.fill(Palette.outline).offset(y: 3)
                    shape.fill(.white)
                    shape.strokeBorder(Palette.outline, lineWidth: 2)
                }
            }
            .overlay(alignment: .bottom) {
                ZStack {
                    Triangle().fill(Palette.outline).frame(width: size * 1.1, height: size * 0.75)
                    Triangle().fill(.white).frame(width: size * 0.7, height: size * 0.48).offset(y: -size * 0.16)
                }
                .offset(x: tailX, y: size * 0.7)
            }
            .id(text)
            .transition(.speech)
    }
}

extension AnyTransition {
    /// 台詞の札の入れ替え。新しい札はぽんと出て、古い札はすぐ消える（2枚の字が重なって見えない）
    static var speech: AnyTransition {
        .asymmetric(insertion: .scale(scale: 0.85, anchor: .bottom).combined(with: .opacity),
                    removal: AnyTransition.opacity.animation(.linear(duration: 0.06)))
    }
}

struct Triangle: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// お祝いの粒。その子の気配で飛ぶ：火の粉（とろび）・墨の飛沫（かすれ）・淡い金の星（おぼろ）
struct Burst: View {
    var species: Species
    var start: Date

    var body: some View {
        TimelineView(.animation) { ctx in
            Canvas { g, size in
                let t = ctx.date.timeIntervalSince(start)
                guard t < 1.8 else { return }
                let c = CGPoint(x: size.width / 2, y: size.height * 0.42)
                for i in 0..<26 {
                    let a = Double(i) / 26 * 2 * .pi + Double(i % 3) * 0.21
                    let speed = 120 + Double((i * 37) % 90)
                    let d = speed * t * (1 - t / 3.2)
                    let p = CGPoint(x: c.x + cos(a) * d, y: c.y + sin(a) * d + 40 * t * t)
                    let alpha = max(0, 1 - t / 1.8)
                    let r = 3 + Double(i % 4)
                    g.opacity = alpha
                    g.fill(Path(ellipseIn: CGRect(x: p.x - r / 2, y: p.y - r / 2, width: r, height: r)), with: .color(color(i)))
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func color(_ i: Int) -> Color {
        switch species {
        case .bearded: i % 4 == 0 ? Palette.chill : Palette.flame
        case .leopard: Palette.sumi
        case .crested: i % 2 == 0 ? Color(red: 0.93, green: 0.85, blue: 0.6) : Palette.inkSoft.opacity(0.5)
        }
    }
}

/// アイコン：Grok で描いたもの（Assets の icon-<名前>）があればそれ、無ければ SF Symbols
struct Icon: View {
    var asset: String
    var system: String
    var size: CGFloat = 18

    var body: some View {
        if let img = DrawnArt.named("icon-\(asset)") {
            img.resizable().interpolation(.high).scaledToFit().frame(width: size * 1.5, height: size * 1.5)
        } else {
            Image(systemName: system).font(.system(size: size, weight: .bold))
        }
    }
}

extension View {
    /// 札から1匹のページへ、札が広がるように開く（iOS 18 から。17 はふつうのシート）
    @ViewBuilder func zoomSource(_ id: String, in ns: Namespace.ID) -> some View {
        if #available(iOS 18.0, *) { matchedTransitionSource(id: id, in: ns) } else { self }
    }

    @ViewBuilder func zoomDestination(_ id: String, in ns: Namespace.ID) -> some View {
        if #available(iOS 18.0, *) { navigationTransition(.zoom(sourceID: id, in: ns)) } else { self }
    }
}
