// tools/stage-depth.py が書く。手で直さない（板を描き直したら、流し直す）
import CoreGraphics

/// 3匹の足もとの深さ（1 = 壁、0 = カウンターの手前の縁）。役者を、立っている面と同じだけ傾きでずらす
enum StageDepth {
    static func foot(_ sp: Species, night: Bool) -> CGFloat {
        switch (sp, night) {
        case (.bearded, false): 0.459
        case (.bearded, true): 0.604
        case (.leopard, false): 0.133
        case (.leopard, true): 0.349
        case (.crested, false): 0.671
        case (.crested, true): 0.765
        }
    }
}
