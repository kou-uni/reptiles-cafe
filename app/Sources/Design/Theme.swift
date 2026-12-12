import SwiftUI

/// 色。和紙と墨を地にして、3匹の「とろ火・墨のかすれ・朧」を差し色にする（2026-12-12 本人の名づけから）。
/// 面は平らな色で組む。ぼかしと光は、3匹のまわりの気配（Essence.swift）にだけ使う。
/// 夜は墨の夜（暗い地）に入れ替わる。文字と面の色は昼夜で自動で入れ替わる
enum Palette {
    static let paper = Color(light: 0xF4F1EA, dark: 0x15171C)      // 和紙 ／ 墨の夜
    static let ink = Color(light: 0x1E1F24, dark: 0xECE7DC)        // 墨 ／ 月明かり
    static let inkSoft = Color(light: 0x6B6962, dark: 0x9C978C)
    static let sky = Color(light: 0xF1EEE7, dark: 0x111318)        // 昼の壁
    static let dawn = Color(light: 0xEDEFEA, dark: 0x111318)       // 朝もや
    static let dusk = Color(light: 0xE9A487, dark: 0x8E4B39)       // 夕方の火（線の「高い」にも使う）
    static let home = Color(light: 0xF3E9DF, dark: 0x3B3329)       // 夕方の壁（夜は札の地）
    static let lamp = Color(light: 0xF1DDA8, dark: 0xE8C98A)       // 照明の灯り
    static let night = Color(light: 0x111318, dark: 0x111318)
    static let go = Color(light: 0x4F9E6C, dark: 0x6FBF8A)
    static let stop = Color(light: 0xC8553D, dark: 0xE0735A)       // 朱
    static let mark = Color(light: 0x4E6E8E, dark: 0x8FB0CF)       // 湿度の線（藍鼠）
    static let wood = Color(light: 0xB89574, dark: 0x6E5A48)
    static let woodDark = Color(light: 0x8F6F52, dark: 0x9A7E62)
    static let blush = Color(hex: 0xEFA3A0)
    static let chill = Color(light: 0x8FB3D9, dark: 0x9DBFE3)

    // 3匹の差し色（昼夜で変えない）
    static let sumi = Color(hex: 0x1E1D22)       // かすれ：墨
    static let ember = Color(hex: 0xC9705A)      // とろび：とろ火
    static let flame = Color(hex: 0x7E9BB8)      // とろび：炎の根元の青
    static let haze = Color(hex: 0xE6E1D6)       // おぼろ：朧
    static let moon = Color(hex: 0xF3EFD9)       // おぼろ：朧月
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

/// 字。和文は丸ゴシック（ヒラギノ丸ゴ）、名前と見出しの一部は明朝（墨の手ざわり）、数字は SF の丸い字。
enum Fonts {
    static func mincho(_ size: CGFloat) -> Font { .custom("HiraMinProN-W6", size: size) }
    /// 大きな数字は細めに（クールに見せる）
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .light, design: .rounded).monospacedDigit() }
    static func maru(_ size: CGFloat) -> Font { .custom("HiraMaruProN-W4", size: size) }
    static func number(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy, design: .rounded).monospacedDigit() }
    static func label(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font { .system(size: size, weight: weight, design: .rounded) }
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
    /// 透けるガラス。iOS 26 以降は Liquid Glass、それより前はすりガラス。
    @ViewBuilder func glass(radius: CGFloat = 26) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            self.glassEffect(.regular, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
        } else {
            self.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
        }
    }

    @ViewBuilder func glassCircle() -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            self.glassEffect(.regular, in: Circle())
        } else {
            self.background(.ultraThinMaterial, in: Circle())
        }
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
