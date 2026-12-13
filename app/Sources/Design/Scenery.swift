import SwiftUI

/// 窓の外の景色（2026-12-14 本人「背景を、設定画面から変更できるようにしよう」）。
/// 絵は tools/compose-parts.py が景色ごとに書く：板 stage-<景色>-<昼夜>、奥の板 stage-<景色>-<昼夜>-back.jpg、
/// 設定の見本 window-<景色>。部品の層と深さは景色によらず共通
enum Scenery: String, CaseIterable, Identifiable {
    case ny, hawaii, greece

    static let key = "scenery"
    static let dailyKey = "sceneryDaily"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .ny: "ニューヨーク"
        case .hawaii: "ハワイ"
        case .greece: "エーゲ海"
        }
    }

    /// いまの景色。「毎日 かわる」なら日ごとに順に、そうでなければ選んだもの（はじめはニューヨーク）
    static func current(_ stored: String? = nil, daily: Bool? = nil, on date: Date = .now) -> Scenery {
        let d = UserDefaults.standard
        if daily ?? d.bool(forKey: dailyKey) { return of(date) }
        return Scenery(rawValue: stored ?? d.string(forKey: key) ?? "") ?? .ny
    }

    /// その日の景色（日づけが変わると、となりへ）
    static func of(_ date: Date) -> Scenery {
        let n = Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0
        return allCases[n % allCases.count]
    }

    func plate(_ part: DayPart) -> String { "stage-\(rawValue)-\(part == .night ? "night" : "day")" }
    /// 設定の見本（昼の店。夜の見本は暗くて見分けられない）
    var thumb: String { "window-\(rawValue)" }
}
