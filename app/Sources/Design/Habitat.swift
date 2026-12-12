import SwiftUI

/// カードの窓の中の「すみか」。Grok の `habitat-<種>` があればそれを、無ければ図形で描く。
/// 絵の決まり（docs/design/art-direction.md）：ベタ塗り＋硬い影1段。背景の線は、その色の濃い版（キャラの焦げ茶より弱く）。
/// ぼかし・グラデーションは使わない。傾けると奥ほど少し、手前ほど大きく動く
struct HabitatScene: View {
    var species: Species
    var tilt: CGSize = .zero
    var animated = true

    var body: some View {
        if let ui = UIImage(named: "habitat-\(species.rawValue)") {
            Image(uiImage: ui).resizable().scaledToFill()
                .scaleEffect(1.08)
                .offset(x: -tilt.width * 0.5, y: tilt.height * 0.4)
        } else {
            TimelineView(.animation(minimumInterval: 1 / 30, paused: !animated)) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    let k = Art(size: size, t: t, tilt: tilt)
                    switch species {
                    case .bearded: k.desert(&ctx)
                    case .leopard: k.den(&ctx)
                    case .crested: k.jungle(&ctx)
                    }
                }
            }
        }
    }
}

/// 図形の絵の道具。座標は 0〜1 で書き、大きさに掛ける
struct Art {
    var size: CGSize
    var t: Double
    var tilt: CGSize

    var w: CGFloat { size.width }
    var h: CGFloat { size.height }

    /// 奥行き d（0＝奥、1＝手前）のずれ
    func px(_ d: CGFloat) -> CGSize { CGSize(width: -tilt.width * (0.3 + d * 1.1), height: tilt.height * (0.2 + d * 0.6)) }

    func pt(_ x: CGFloat, _ y: CGFloat, _ d: CGFloat = 0) -> CGPoint {
        let o = px(d); return CGPoint(x: x * w + o.width, y: y * h + o.height)
    }

    /// 丘の線。ys は左から右への高さ（0〜1）。下は窓の外まで塗る
    func hill(_ ys: [CGFloat], _ d: CGFloat) -> Path {
        let n = CGFloat(ys.count - 1)
        let o = px(d)
        let pts = ys.enumerated().map { CGPoint(x: -0.15 * w + CGFloat($0.offset) / n * 1.3 * w + o.width, y: $0.element * h + o.height) }
        var p = Path()
        p.move(to: CGPoint(x: pts[0].x, y: h + 20))
        p.addLine(to: pts[0])
        for i in 1..<pts.count {
            let m = CGPoint(x: (pts[i - 1].x + pts[i].x) / 2, y: (pts[i - 1].y + pts[i].y) / 2)
            p.addQuadCurve(to: m, control: pts[i - 1])
        }
        p.addLine(to: pts[pts.count - 1])
        p.addLine(to: CGPoint(x: pts[pts.count - 1].x, y: h + 20))
        p.closeSubpath()
        return p
    }

    func star(_ c: CGPoint, _ r1: CGFloat, _ r2: CGFloat, _ n: Int, _ rot: Double = 0) -> Path {
        var p = Path()
        for i in 0..<(n * 2) {
            let a = Double(i) * .pi / Double(n) + rot
            let r = i.isMultiple(of: 2) ? r1 : r2
            let q = CGPoint(x: c.x + CGFloat(cos(a)) * r, y: c.y + CGFloat(sin(a)) * r)
            i == 0 ? p.move(to: q) : p.addLine(to: q)
        }
        p.closeSubpath()
        return p
    }

    func leaf(_ len: CGFloat, _ wid: CGFloat) -> Path {
        var p = Path()
        p.move(to: .zero)
        p.addQuadCurve(to: CGPoint(x: len, y: 0), control: CGPoint(x: len * 0.45, y: -wid))
        p.addQuadCurve(to: .zero, control: CGPoint(x: len * 0.45, y: wid))
        return p
    }

    func ink(_ ctx: inout GraphicsContext, _ p: Path, _ fill: UInt32, _ line: UInt32, _ lw: CGFloat = 2) {
        ctx.fill(p, with: .color(Color(hex: fill)))
        ctx.stroke(p, with: .color(Color(hex: line)), style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))
    }

    func band(_ ctx: inout GraphicsContext, _ from: CGFloat, _ color: UInt32) {
        ctx.fill(Path(CGRect(x: -40, y: from * h, width: w + 80, height: h)), with: .color(Color(hex: color)))
    }

    // MARK: とろび：昼の砂漠。大きな太陽、砂丘、日なたの岩

    func desert(_ ctx: inout GraphicsContext) {
        band(&ctx, 0, 0xFFD98A)
        band(&ctx, 0.32, 0xFFC86E)
        // 太陽：光の歯がゆっくり回る
        let sc = pt(0.74, 0.19, 0)
        ink(&ctx, star(sc, w * 0.25, w * 0.165, 12, t * 0.12), 0xFFE7A0, 0xF0B04E, 2)
        ink(&ctx, Path(ellipseIn: CGRect(x: sc.x - w * 0.12, y: sc.y - w * 0.12, width: w * 0.24, height: w * 0.24)), 0xFFF6D2, 0xF0B04E, 2.5)
        ctx.fill(Path(ellipseIn: CGRect(x: sc.x - w * 0.07, y: sc.y - w * 0.085, width: w * 0.06, height: w * 0.04)), with: .color(.white))
        // 雲ひとつ
        let cl = pt(0.2 + CGFloat(sin(t * 0.2)) * 0.03, 0.14, 0.1)
        var cloud = Path()
        for (dx, dy, r) in [(0.0, 0.0, 0.06), (0.06, -0.025, 0.07), (0.13, 0.0, 0.055)] {
            cloud.addEllipse(in: CGRect(x: cl.x + w * dx - w * r, y: cl.y + w * dy - w * r, width: w * r * 2, height: w * r * 2))
        }
        ctx.fill(cloud, with: .color(Color(hex: 0xFFF8E6)))
        // 砂丘：奥・中・手前
        ink(&ctx, hill([0.50, 0.44, 0.52, 0.42, 0.48], 0.15), 0xF6B66E, 0xE0924A)
        ink(&ctx, hill([0.62, 0.56, 0.60, 0.66, 0.58], 0.4), 0xEE9A52, 0xD07A38)
        ink(&ctx, hill([0.70, 0.76, 0.72, 0.68, 0.74], 0.4).offsetBy(dx: 0, dy: h * 0.05), 0xD9803C, 0xB8642A)
        // サボテン
        let cb = pt(0.12, 0.62, 0.55)
        let cw = w * 0.075
        var cactus = Path(roundedRect: CGRect(x: cb.x - cw / 2, y: cb.y - h * 0.17, width: cw, height: h * 0.2), cornerRadius: cw / 2)
        cactus.addPath(Path(roundedRect: CGRect(x: cb.x - cw * 1.35, y: cb.y - h * 0.12, width: cw * 0.6, height: h * 0.08), cornerRadius: cw * 0.3))
        cactus.addPath(Path(roundedRect: CGRect(x: cb.x + cw * 0.75, y: cb.y - h * 0.145, width: cw * 0.6, height: h * 0.07), cornerRadius: cw * 0.3))
        ink(&ctx, cactus, 0x6CC24A, 0x2E6B2A)
        ctx.fill(Path(roundedRect: CGRect(x: cb.x - cw * 0.12, y: cb.y - h * 0.16, width: cw * 0.22, height: h * 0.15), cornerRadius: 3), with: .color(Color(hex: 0x9BDB6E)))
        // 手前の砂
        ink(&ctx, hill([0.84, 0.80, 0.83, 0.79, 0.82], 0.8), 0xF2B266, 0xC9773A)
        // 日なたの岩（ここに立つ）
        let rc = pt(0.5, 0.86, 0.75)
        let rock = Path(roundedRect: CGRect(x: rc.x - w * 0.34, y: rc.y - h * 0.05, width: w * 0.68, height: h * 0.13), cornerRadius: h * 0.05)
        ink(&ctx, rock, 0xB7876A, 0x6E4230, 2.5)
        ctx.fill(Path(roundedRect: CGRect(x: rc.x - w * 0.3, y: rc.y - h * 0.04, width: w * 0.6, height: h * 0.035), cornerRadius: h * 0.018), with: .color(Color(hex: 0xD9AE8E)))
        // 草
        for (x, d) in [(0.86, 0.7), (0.93, 0.9), (0.06, 0.85)] {
            let g = pt(CGFloat(x), 0.84, CGFloat(d))
            var p = Path()
            for a in [-0.5, 0.0, 0.45] {
                p.move(to: g); p.addLine(to: CGPoint(x: g.x + CGFloat(sin(a + sin(t * 1.4) * 0.08)) * w * 0.06, y: g.y - w * 0.07))
            }
            ctx.stroke(p, with: .color(Color(hex: 0x8A9A3A)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        }
    }

    // MARK: かすれ：夕暮れの岩場。すももの空、月、砂岩のアーチ、木のシェルター

    func den(_ ctx: inout GraphicsContext) {
        band(&ctx, 0, 0x5E3FA8)
        band(&ctx, 0.36, 0x7A55BE)
        band(&ctx, 0.52, 0x9568C4)
        // 星：またたく
        let stars: [(CGFloat, CGFloat, CGFloat)] = [(0.12, 0.1, 5), (0.32, 0.18, 3.5), (0.55, 0.08, 4), (0.86, 0.3, 3), (0.22, 0.32, 3), (0.68, 0.24, 3.5), (0.9, 0.06, 4.5)]
        for (i, s) in stars.enumerated() {
            let a = 0.55 + 0.45 * sin(t * 1.8 + Double(i) * 1.7)
            ctx.opacity = a
            ctx.fill(star(pt(s.0, s.1, 0), s.2 * 1.6, s.2 * 0.45, 4), with: .color(Color(hex: 0xFFE9A8)))
        }
        ctx.opacity = 1
        // 三日月
        let mc = pt(0.78, 0.13, 0)
        let mr = w * 0.09
        let moon = Path(ellipseIn: CGRect(x: mc.x - mr, y: mc.y - mr, width: mr * 2, height: mr * 2))
            .subtracting(Path(ellipseIn: CGRect(x: mc.x - mr * 0.45, y: mc.y - mr * 1.15, width: mr * 2, height: mr * 2)))
        ink(&ctx, moon, 0xFFE9A8, 0xE0B85A, 2)
        // 砂岩のアーチ（奥）
        let ab = pt(0.3, 0.7, 0.2)
        var arch = Path(roundedRect: CGRect(x: ab.x - w * 0.36, y: ab.y - h * 0.4, width: w * 0.62, height: h * 0.45), cornerRadius: w * 0.16)
        arch = arch.subtracting(Path(roundedRect: CGRect(x: ab.x - w * 0.2, y: ab.y - h * 0.26, width: w * 0.3, height: h * 0.4), cornerRadius: w * 0.15))
        ink(&ctx, arch, 0xC97A5A, 0x7A3E2E, 2.5)
        ctx.fill(Path(roundedRect: CGRect(x: ab.x - w * 0.33, y: ab.y - h * 0.385, width: w * 0.5, height: h * 0.04), cornerRadius: h * 0.02), with: .color(Color(hex: 0xE09878)))
        // 岩（右奥）
        ink(&ctx, hill([0.78, 0.6, 0.5, 0.46, 0.52], 0.3).offsetBy(dx: w * 0.35, dy: 0), 0xA8604A, 0x6A3426, 2.5)
        // 地面
        ink(&ctx, hill([0.78, 0.75, 0.77, 0.74, 0.76], 0.6), 0x9A5E48, 0x5E3426)
        ink(&ctx, hill([0.9, 0.88, 0.9, 0.87, 0.89], 0.85), 0x87503C, 0x5E3426)
        // 木のシェルター（半分の丸太）
        let lc = pt(0.86, 0.8, 0.7)
        let lr = w * 0.2
        var log = Path()
        log.addArc(center: lc, radius: lr, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        log.closeSubpath()
        ink(&ctx, log, 0x8F5228, 0x4A2614, 2.5)
        var hole = Path()
        hole.addArc(center: lc, radius: lr * 0.62, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        hole.closeSubpath()
        ctx.fill(hole, with: .color(Color(hex: 0x3A2016)))
        for k in [0.78, 0.9] {
            var ring = Path()
            ring.addArc(center: lc, radius: lr * CGFloat(k), startAngle: .degrees(200), endAngle: .degrees(250), clockwise: false)
            ctx.stroke(ring, with: .color(Color(hex: 0xB87444)), lineWidth: 1.6)
        }
        // 小石
        for (x, y, r) in [(0.14, 0.9, 0.035), (0.22, 0.93, 0.022), (0.62, 0.94, 0.028)] {
            let c = pt(CGFloat(x), CGFloat(y), 0.9)
            ink(&ctx, Path(ellipseIn: CGRect(x: c.x - w * CGFloat(r), y: c.y - w * CGFloat(r) * 0.7, width: w * CGFloat(r) * 2, height: w * CGFloat(r) * 1.4)), 0xC9A88E, 0x6E4A38, 1.8)
        }
    }

    // MARK: おぼろ：夜のジャングル。大きな葉、斜めの枝、ほたる

    func jungle(_ ctx: inout GraphicsContext) {
        band(&ctx, 0, 0x116E62)
        band(&ctx, 0.5, 0x0E5E54)
        // 奥の葉
        for (x, y, a, l) in [(-0.05, 0.1, 0.5, 0.55), (1.05, 0.05, 2.6, 0.6), (0.5, -0.05, 1.7, 0.42), (1.02, 0.45, 3.0, 0.45)] {
            leafAt(&ctx, x, y, a + sin(t * 0.7 + x * 3) * 0.04, l, 0.2, 0x1B8A62, 0x0B4A3A)
        }
        // ほたる
        for i in 0..<11 {
            let fx = 0.08 + 0.84 * CGFloat((i * 37 % 100)) / 100 + CGFloat(sin(t * 0.5 + Double(i))) * 0.03
            let fy = 0.12 + 0.6 * CGFloat((i * 61 % 100)) / 100 + CGFloat(cos(t * 0.4 + Double(i) * 2)) * 0.03
            let c = pt(fx, fy, 0.3)
            ctx.opacity = 0.4 + 0.6 * max(0, sin(t * 2.2 + Double(i) * 1.3))
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 5, y: c.y - 5, width: 10, height: 10)), with: .color(Color(hex: 0xFFE38A).opacity(0.35)))
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 2.5, y: c.y - 2.5, width: 5, height: 5)), with: .color(Color(hex: 0xFFF2B8)))
        }
        ctx.opacity = 1
        // 斜めの枝（ここに立つ）
        let a = pt(-0.1, 0.92, 0.7), b = pt(1.1, 0.76, 0.7)
        var br = Path(); br.move(to: a); br.addLine(to: b)
        ctx.stroke(br, with: .color(Color(hex: 0x4A2614)), style: StrokeStyle(lineWidth: h * 0.085, lineCap: .round))
        ctx.stroke(br, with: .color(Color(hex: 0x9A5A2E)), style: StrokeStyle(lineWidth: h * 0.085 - 5, lineCap: .round))
        ctx.stroke(br.offsetBy(dx: 0, dy: -h * 0.018), with: .color(Color(hex: 0xC07A44)), style: StrokeStyle(lineWidth: h * 0.016, lineCap: .round))
        // 枝の小さな葉
        leafAt(&ctx, 0.66, 0.79, -1.2 + sin(t * 1.1) * 0.08, 0.16, 0.75, 0x3CC07A, 0x14583C)
        leafAt(&ctx, 0.3, 0.87, -2.0 + sin(t * 1.3) * 0.08, 0.13, 0.75, 0x3CC07A, 0x14583C)
        // 手前の葉
        leafAt(&ctx, -0.08, 0.98, -0.6 + sin(t * 0.9) * 0.05, 0.5, 1, 0x2FBF71, 0x0B4A3A)
        leafAt(&ctx, 1.08, 1.0, -2.5 + sin(t * 0.8 + 1) * 0.05, 0.46, 1, 0x27A862, 0x0B4A3A)
    }

    /// 葉：根元 (x,y)、向き a（ラジアン）、長さ l（幅に対して）。主脈と側脈つき
    func leafAt(_ ctx: inout GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ a: Double, _ l: CGFloat, _ d: CGFloat, _ fill: UInt32, _ line: UInt32) {
        let o = pt(x, y, d)
        let len = w * l
        var c = ctx
        c.translateBy(x: o.x, y: o.y)
        c.rotate(by: .radians(a))
        let p = leaf(len, len * 0.36)
        ink(&c, p, fill, line, 2.5)
        var v = Path(); v.move(to: CGPoint(x: len * 0.05, y: 0)); v.addLine(to: CGPoint(x: len * 0.9, y: 0))
        for k in stride(from: 0.25, through: 0.75, by: 0.17) {
            let s = CGPoint(x: len * k, y: 0)
            v.move(to: s); v.addLine(to: CGPoint(x: s.x + len * 0.1, y: -len * 0.13))
            v.move(to: s); v.addLine(to: CGPoint(x: s.x + len * 0.1, y: len * 0.13))
        }
        c.stroke(v, with: .color(Color(hex: line).opacity(0.55)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
    }
}

#Preview {
    HStack {
        ForEach(Species.allCases) { s in
            HabitatScene(species: s).frame(width: 120, height: 170).clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}
