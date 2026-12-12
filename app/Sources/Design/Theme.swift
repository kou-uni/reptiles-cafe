import SwiftUI

/// 色。ゲームの画面に倣う（2026-12-12 本人「どれも AI ぽい」「ポケモンのカード集めの App が参考」→ docs/design/game-ui.md）。
/// 地は静かな青白、その上に彩度の高いもの（3匹の札・押すボタン・数字）を2〜3個だけ置く。
/// 和紙色＋墨＋くすんだ差し色は、AI が作る画面の型そのものだったので捨てた。
/// 名前は前のまま（どの画面も同じ名前で色を引くため）、中身を入れ替えた
enum Palette {
    static let paper = Color(light: 0xFFFFFF, dark: 0x1F2A44)      // 板（パネル）の地
    static let ink = Color(light: 0x22314F, dark: 0xF1F5FF)        // 字と縁：紺
    static let inkSoft = Color(light: 0x6A7A96, dark: 0xA3B1CC)
    /// 縁取りの紺。昼夜で変えない（夜に白くすると、白い字の縁が消える）
    static let outline = Color(hex: 0x1B2540)
    static let line = Color(light: 0xD5E1F0, dark: 0x30406A)       // 板の縁
    static let edge = Color(light: 0xBFD0E6, dark: 0x141C30)       // 板の下の厚み
    static let sky = Color(light: 0xE6EEF9, dark: 0x121A2C)        // 昼の地
    static let dawn = Color(light: 0xE5F3F1, dark: 0x121A2C)       // 朝の地
    static let dusk = Color(light: 0xFF8A4C, dark: 0xFF9A62)       // 線の「高い」
    static let home = Color(light: 0xF6E8F0, dark: 0x2A2440)       // 夕方の地（夜は札の地）
    static let lamp = Color(light: 0xFFC93C, dark: 0xFFD45C)       // 照明・星
    static let night = Color(light: 0x121A2C, dark: 0x121A2C)
    static let go = Color(light: 0x2FBF63, dark: 0x45D27A)
    static let stop = Color(light: 0xFF5A5F, dark: 0xFF6E72)
    static let mark = Color(light: 0x3D9BFF, dark: 0x6BB4FF)       // 湿度の線
    static let wood = Color(light: 0xC58B5A, dark: 0x8A6446)
    static let woodDark = Color(light: 0x9A6A42, dark: 0xB08560)
    static let blush = Color(hex: 0xFF9DB0)
    static let chill = Color(light: 0x3D9BFF, dark: 0x6BB4FF)

    // 3匹の色（昼夜で変えない）。札の地・判子・気配に使う
    static let ember = Color(hex: 0xFF6B3D)      // とろび：火
    static let flame = Color(hex: 0x3D9BFF)      // とろび：炎の根元の青
    static let sumi = Color(hex: 0x6C4DF0)       // かすれ：墨（夜の紫）
    static let haze = Color(hex: 0x21C7B5)       // おぼろ：朧（月夜の碧）
    static let moon = Color(hex: 0xC9F5EE)       // おぼろ：朧月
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

/// アプリの名前。縁取りの太い字
struct AppMark: View {
    var size: CGFloat = 13
    var body: some View {
        GameText("爬虫類カフェ", size: size, fill: .white, stroke: Palette.outline, width: size * 0.16, drop: size * 0.14)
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
        return a.contains("-night") ? .night : a.contains("-dusk") ? .dusk : a.contains("-dawn") ? .dawn : nil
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
