// 生成物：tools/import-pack5.py が書く。手で直さない
import CoreGraphics

extension Act {
    /// 動画（正方形）の中で、ホームポーズの体が占める枠（0〜1）。舞台ではこの枠を居場所に合わせる
    static func box(_ sp: Species) -> CGRect {
        switch sp {
        case .bearded: CGRect(x: 0.1696, y: 0.1661, width: 0.6857, height: 0.6750)
        case .leopard: CGRect(x: 0.1911, y: 0.1857, width: 0.7107, height: 0.6196)
        case .crested: CGRect(x: 0.1732, y: 0.1875, width: 0.6375, height: 0.6286)
        }
    }
}
