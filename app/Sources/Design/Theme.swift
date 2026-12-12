import SwiftUI

/// 色。平らな色面だけで組む（グラデーション・影・虹色は使わない）。
/// 地の色は Walk and Talk の LP（paper / sky / dawn / dusk / home / ink / go / stop / mark）から引き継ぐ。
enum Palette {
    static let paper = Color(hex: 0xF7F4EE)
    static let ink = Color(hex: 0x17212B)
    static let inkSoft = Color(hex: 0x5B6670)
    static let sky = Color(hex: 0xDFEAF2)
    static let dawn = Color(hex: 0xCFE8DC)
    static let dusk = Color(hex: 0xF8CDAA)
    static let home = Color(hex: 0xEFE2B0)
    static let go = Color(hex: 0x35C873)
    static let stop = Color(hex: 0xEF5350)
    static let mark = Color(hex: 0x1D5A8C)
    static let wood = Color(hex: 0xC9935F)
    static let woodDark = Color(hex: 0xA8743F)
    static let blush = Color(hex: 0xF59A9A)
    static let chill = Color(hex: 0x8EC5F0)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: alpha)
    }
}

/// 字。和文は丸ゴシック（ヒラギノ丸ゴ）、数字は SF の丸い字の太字。
enum Fonts {
    static func maru(_ size: CGFloat) -> Font { .custom("HiraMaruProN-W4", size: size) }
    static func number(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy, design: .rounded).monospacedDigit() }
    static func label(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font { .system(size: size, weight: weight, design: .rounded) }
}

/// 時間帯で壁の色が変わる。夜も暗くしない（家の灯りの色）。
enum DayPart {
    case dawn, day, dusk, night

    init(_ date: Date = .now) {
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
        case .dusk: Palette.dusk
        case .night: Palette.home
        }
    }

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
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.55), value: configuration.isPressed)
    }
}
