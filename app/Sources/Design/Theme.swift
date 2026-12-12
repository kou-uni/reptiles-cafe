import SwiftUI

/// 色。小さな爬虫類カフェ（2026-12-12 本人「色なども非常に AI くさい」→ docs/design/art-direction.md）。
/// 木の壁・焦げ茶の線・クリームの板。差し色は 赤茶・からし・葉・青緑・すもも。
/// 捨てたもの：紺の縁、青白の地、虹色の箔、パステル（AI の画面の型）。夜は紺ではなく、灯りの残る焦げ茶。
/// 名前は前のまま（どの画面も同じ名前で色を引くため）、中身を入れ替えた
enum Palette {
    static let paper = Color(light: 0xFFF8EA, dark: 0x3B2A22)      // 板（パネル）の地：クリーム
    static let ink = Color(light: 0x2B1A12, dark: 0xFBEFD8)        // 字：焦げ茶
    static let inkSoft = Color(light: 0x8A6A52, dark: 0xCDB396)
    /// 縁取りの焦げ茶。昼夜で変えない（夜に白くすると、白い字の縁が消える）
    static let outline = Color(hex: 0x2B1A12)
    static let line = Color(light: 0xE8D2AE, dark: 0x5C4434)       // 板の縁
    static let edge = Color(light: 0xC99E6C, dark: 0x1A100B)       // 板の下の厚み
    static let sky = Color(light: 0xF6EEDC, dark: 0x24170F)        // 昼の地（シート）
    static let dawn = Color(light: 0xF3EBD6, dark: 0x24170F)       // 朝の地
    static let dusk = Color(light: 0xF08A3C, dark: 0xFF9F5A)       // 線の「高い」
    static let home = Color(light: 0xF4DDC0, dark: 0x2E1E18)       // 夕方の地
    static let lamp = Color(light: 0xFFC233, dark: 0xFFCF4D)       // 照明・星：からし
    static let night = Color(light: 0x24170F, dark: 0x24170F)
    static let go = Color(light: 0x5DBB3F, dark: 0x6FCB4F)         // 葉
    static let stop = Color(light: 0xF2553C, dark: 0xFF6A50)       // トマト
    static let mark = Color(light: 0x3FA9E0, dark: 0x62BCEB)       // 湿度の線：空
    static let wood = Color(light: 0xC9844A, dark: 0x8A5A36)
    static let woodDark = Color(light: 0x8F5228, dark: 0xB07A50)
    static let blush = Color(hex: 0xFF9DB0)
    static let chill = Color(light: 0x3FA9E0, dark: 0x62BCEB)

    // 3匹の色（昼夜で変えない）。札の地・判子・気配に使う
    static let ember = Color(hex: 0xE0603A)      // とろび：赤茶（砂漠の夕日）
    static let flame = Color(hex: 0x3FA9E0)      // とろび：炎の根元の青
    static let sumi = Color(hex: 0x7B4BC9)       // かすれ：すもも（夕暮れの岩場）
    static let haze = Color(hex: 0x1FA59A)       // おぼろ：青緑（夜のジャングル）
    static let moon = Color(hex: 0xFFE9A8)       // 月・ほたる
    /// カードの上の地と字（昼夜で変えない。カードは「もの」なので、夜でも同じ色）
    static let cream = Color(hex: 0xFFF3D6)

    // 仕上げ（2026-12-12 本人「色がそれぞれ意味なく違うのが安っぽい」）。
    // ふだんの道具は 紙・胡桃・真鍮 の3つで組む。色は「意味があるとき」だけ：よい／さむい／気になる
    static let walnut = Color(hex: 0x3A2418)     // 選んでいるもの（タブ・おるすばん中）
    static let brass = Color(hex: 0xA97C3C)      // 印の金（光らせない）
    static let keyTop = Color(hex: 0xFFFCF4)     // 押せる板の上
    static let keyBottom = Color(hex: 0xF4E6CB)  // 押せる板の下（紙の陰）
    static let sage = Color(hex: 0x6E9460)       // よい
    static let frost = Color(hex: 0x5F87A3)      // さむい
    static let rust = Color(hex: 0xB0553A)       // 気になる（ゆるい・たべない・あつい）
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: alpha)
    }

    /// 昼（明るい地）と夜（暗い地）で入れ替わる色
    init(light: UInt32, dark: UInt32) {
        #if canImport(UIKit)
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(Color(hex: dark)) : UIColor(Color(hex: light)) })
        #else
        self.init(hex: light)   // アイコンを描く道具（macOS のコマンド）では昼の色
        #endif
    }
}

/// 字。1系統だけ：M PLUS Rounded 1c（OFL、Resources/Fonts）。ゲームの UI に多い太い丸ゴシック。
/// 名前・数字・ボタンは極太（Black / ExtraBold）、本文は Medium。数字は縁取り（GameText）で出す
enum Fonts {
    static func name(_ size: CGFloat) -> Font { .custom("RoundedMplus1c-Black", size: size) }
    static func mincho(_ size: CGFloat) -> Font { .custom("RoundedMplus1c-ExtraBold", size: size) }   // 見出し（名前は昔の名残）
    static func maru(_ size: CGFloat) -> Font { .custom("RoundedMplus1c-Medium", size: size) }        // 本文・吹き出し
    static func button(_ size: CGFloat) -> Font { .custom("RoundedMplus1c-ExtraBold", size: size) }
    static func display(_ size: CGFloat) -> Font { .custom("RoundedMplus1c-Black", size: size).monospacedDigit() }
    static func number(_ size: CGFloat) -> Font { .custom("RoundedMplus1c-Black", size: size).monospacedDigit() }
    static func label(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .custom(weight == .regular || weight == .medium || weight == .light ? "RoundedMplus1c-Medium" : "RoundedMplus1c-ExtraBold", size: size)
    }

    /// 行の箱（hhea 1075/-320）を字の箱（typo 860/-140）まで詰める。縁取りの数字を重ねるときに使う
    static func trim(_ size: CGFloat) -> EdgeInsets {
        EdgeInsets(top: -0.2 * size, leading: 0, bottom: -0.17 * size, trailing: 0)
    }
}

/// アプリの名前。看板の字：細い縁と、字間を少し空けた白
struct AppMark: View {
    var size: CGFloat = 13
    var body: some View {
        GameText("爬虫類カフェ", size: size, fill: .white, stroke: Palette.outline, width: size * 0.09, drop: 0)
            .tracking(size * 0.06)
    }
}

/// 時間帯で壁の色が変わる。夜は墨の夜（暗い地）。夜に照明をつけて様子を見るとき、画面がまぶしくない
enum DayPart {
    case dawn, day, dusk, night

    init(_ date: Date = .now) {
        #if DEBUG
        if let f = DayPart.forced { self = f; return }
        #endif
        switch Calendar.current.component(.hour, from: date) {
        case 5..<9: self = .dawn
        case 9..<16: self = .day
        case 16..<19: self = .dusk
        default: self = .night
        }
    }

    var wall: Color {
        switch self {
        case .dawn: Palette.dawn
        case .day: Palette.sky
        case .dusk: Palette.home
        case .night: Palette.night
        }
    }

    var scheme: ColorScheme { self == .night ? .dark : .light }

    #if DEBUG
    /// 画面の確認用：-night / -dusk / -dawn で時間帯を決め打ち
    static var forced: DayPart? {
        let a = ProcessInfo.processInfo.arguments
        return a.contains("-night") ? .night : a.contains("-dusk") ? .dusk : a.contains("-dawn") ? .dawn : a.contains("-day") ? .day : nil
    }
    #endif

    var greeting: String {
        switch self {
        case .dawn: "おはよう"
        case .day: "こんにちは"
        case .dusk: "こんばんは"
        case .night: "おやすみの時間"
        }
    }
}

extension View {
    /// 板。白い面＋薄い縁＋下に厚み（ぼかしの影は使わない。ぼかしは「ウェブのカード」に見える）。
    /// 以前はすりガラス（Liquid Glass）だった。名前はそのまま、中身をゲームの板に替えた
    func glass(radius: CGFloat = 26) -> some View {
        modifier(PlateStyle(shape: RoundedRectangle(cornerRadius: radius, style: .continuous)))
    }

    func glassCircle() -> some View {
        modifier(PlateStyle(shape: Circle()))
    }
}

struct PlateStyle<S: InsettableShape>: ViewModifier {
    var shape: S
    var fill: Color = Palette.paper
    var thick: CGFloat = 4
    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    shape.fill(Palette.edge).offset(y: thick)
                    shape.fill(fill)
                    shape.strokeBorder(Palette.line, lineWidth: 2)
                }
            }
            .padding(.bottom, thick)
    }
}

/// 押すとふにっと縮むボタン
struct SquishStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .brightness(configuration.isPressed ? -0.03 : 0)
            .animation(configuration.isPressed ? .spring(duration: 0.12) : .spring(duration: 0.4, bounce: 0.45),
                       value: configuration.isPressed)
    }
}
