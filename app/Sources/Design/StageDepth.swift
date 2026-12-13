// tools/stage-depth.py が書く。手で直さない（板を描き直したら、流し直す）
import CoreGraphics

/// 3匹の足もとの深さ（1 = 壁、0 = カウンターの手前の縁）。役者を、立っている面と同じだけ傾きでずらす
enum StageDepth {
    static func foot(_ sp: Species, night: Bool) -> CGFloat {
        switch (sp, night) {
        case (.bearded, false): 0.486
        case (.bearded, true): 0.514
        case (.leopard, false): 0.208
        case (.leopard, true): 0.22
        case (.crested, false): 0.49
        case (.crested, true): 0.471
        }
    }
}
