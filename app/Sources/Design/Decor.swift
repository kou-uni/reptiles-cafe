import SwiftUI

/// 葉っぱ1枚（2本の弧）
struct Leaf: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.minX + r.width * 0.05, y: r.minY + r.height * 0.05))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY), control: CGPoint(x: r.maxX - r.width * 0.05, y: r.maxY - r.height * 0.05))
        p.closeSubpath()
        return p
    }
}

/// 葉の房。壁の隅に置く（平らな色だけ）
struct LeafSpray: View {
    var color: Color
    var size: CGFloat = 160

    var body: some View {
        ZStack {
            ForEach(0..<5, id: \.self) { i in
                Leaf()
                    .fill(color)
                    .frame(width: size * 0.34, height: size * 0.62)
                    .offset(y: -size * 0.28)
                    .rotationEffect(.degrees(Double(i - 2) * 26))
            }
        }
        .frame(width: size, height: size)
    }
}

/// 子たちが乗る木の枝
struct Branch: View {
    var width: CGFloat

    var body: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(Palette.wood).frame(width: width, height: 20)
            Capsule().fill(Palette.woodDark).frame(width: width * 0.16, height: 6).offset(x: width * 0.18, y: 2)
            Capsule().fill(Palette.woodDark).frame(width: width * 0.10, height: 6).offset(x: width * 0.66, y: -2)
            Leaf().fill(Palette.go.opacity(0.85)).frame(width: 22, height: 30)
                .rotationEffect(.degrees(-35)).offset(x: width - 18, y: -18)
            Leaf().fill(Palette.go.opacity(0.65)).frame(width: 18, height: 24)
                .rotationEffect(.degrees(30)).offset(x: width - 4, y: -10)
        }
        .frame(width: width, height: 20, alignment: .leading)
    }
}

/// 映像が無いときの代わりの絵（ケージの中・寝ている子）。言葉は下に添える
struct CagePlaceholder: View {
    var species: Species
    var line: String
    var busy = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                species.tint
                if scheme == .dark { Palette.night.opacity(0.62) }   // 夜は暗いケージ
                // 床（ヤシガラ）
                Ellipse().fill(Palette.wood.opacity(0.35))
                    .frame(width: w * 1.3, height: h * 0.5).offset(y: h * 0.42)
                // 植物
                LeafSpray(color: Palette.go.opacity(0.35), size: h * 0.7).offset(x: w * 0.36, y: h * 0.05)
                LeafSpray(color: Palette.go.opacity(0.25), size: h * 0.5).offset(x: -w * 0.40, y: h * 0.14)
                // 枝と子
                Capsule().fill(Palette.wood).frame(width: w * 0.46, height: 12)
                    .rotationEffect(.degrees(-6)).offset(x: -w * 0.04, y: h * 0.17)
                ActorFigure(species: species, loop: busy ? .idle : .sleep, height: h * 0.32)
                    .offset(x: -w * 0.05, y: -h * 0.02)
                VStack(spacing: 6) {
                    Spacer()
                    HStack(spacing: 8) {
                        if busy { ProgressView().tint(Palette.ink) }
                        Text(line).font(Fonts.maru(13)).foregroundStyle(Palette.ink)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 7)
                    .glass(radius: 14)
                    .padding(.bottom, 12)
                }
            }
        }
    }
}

#Preview {
    VStack {
        CagePlaceholder(species: .bearded, line: "つないでいます…", busy: true).aspectRatio(16 / 9, contentMode: .fit)
        CagePlaceholder(species: .leopard, line: "映像が届いていない").aspectRatio(16 / 9, contentMode: .fit)
        Branch(width: 300).padding()
    }
    .padding().background(Palette.sky)
}
