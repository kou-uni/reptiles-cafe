// アプリの絵を描き出す（macOS で）。make-icon.sh から使う
//   icon  <案> <絵のフォルダ> <AppIcon のフォルダ>   アイコン 1024px を3枚：昼（icon-1024）・夜（-dark）・色付き用（-tinted）
//   proof <絵のフォルダ> <選んだ案> <out.png|.jpg>   3案を、ホーム画面の大きさに縮めて角を丸めた見本（確認用）
//   cut   <in.jpg> <out.png>                      切り抜きだけ（ふちの確かめ用）
//   sheet <out.png>                               子たちの顔の一覧（見た目の確認用）
//
// アイコンは、子をそのまま大きく出す。器や湯気のような小道具は置かない。
// 凝るのは、切り抜きのふち・地の色と光・小さく見たときの読みやすさ。絵は Grok の絵（art/grok）を切り抜いて使う
//   a  とろび1匹。目がほぼまん中に来る寄り
//   b  おるすばんの3匹。寝顔の寄り（クッションは使わない）
//   c  かすれが下の縁から顔をのぞかせる
import AppKit
import SwiftUI
import Vision

// MARK: - 切り抜き

/// Grok の絵（白い紙の地）から子たちだけを取り出す。
/// 形のあらすじは Vision の前景の型。ふちは描かれた線で決め直す：絵の外から「紙の色」をたどって輪郭の線で止め、
/// たどれた所は透かす。線の外がわの半端な画素は、紙の色を引いて半透明にする（暗い地でも白いにじみが出ない）
///   clear：絵の上の多角形。この中では、描かれた線より明るいものは全部たどってよい（子と子のすき間に見えるクッションを抜く）
func cutout(_ path: String, clear: [[CGPoint]] = []) -> NSImage {
    guard let src = NSImage(contentsOfFile: path),
          let cg = src.cgImage(forProposedRect: nil, context: nil, hints: nil) else { fatalError("絵が読めない: \(path)") }
    let w = cg.width, h = cg.height, n = w * h
    let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
    var px = [UInt8](repeating: 0, count: n * 4)
    px.withUnsafeMutableBytes {
        let c = CGContext(data: $0.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: srgb,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
    }

    // 1. Vision の型（あらすじ）
    let handler = VNImageRequestHandler(cgImage: cg)
    let req = VNGenerateForegroundInstanceMaskRequest()
    try! handler.perform([req])
    guard let obs = req.results?.first,
          let buf = try? obs.generateScaledMaskForImage(forInstances: obs.allInstances, from: handler) else { fatalError("主役が見つからない: \(path)") }
    var mask = [Float](repeating: 0, count: n)
    CVPixelBufferLockBaseAddress(buf, .readOnly)
    let mb = CVPixelBufferGetBaseAddress(buf)!.assumingMemoryBound(to: Float32.self), ms = CVPixelBufferGetBytesPerRow(buf) / 4
    for y in 0..<h { for x in 0..<w { mask[y * w + x] = mb[y * ms + x] } }
    CVPixelBufferUnlockBaseAddress(buf, .readOnly)

    // 2. 紙の色（外周のまん中の値）と、各画素が紙よりどれだけ暗いか
    var rim: [[Int]] = [[], [], []]
    for y in 0..<h { for x in 0..<w where x < 8 || y < 8 || x >= w - 8 || y >= h - 8 { for c in 0..<3 { rim[c].append(Int(px[(y * w + x) * 4 + c])) } } }
    let paper = rim.map { $0.sorted()[$0.count / 2] }
    var dark = [Float](repeating: 0, count: n)
    for i in 0..<n {
        dark[i] = Float(max(0, paper[0] - Int(px[i * 4]), paper[1] - Int(px[i * 4 + 1]), paper[2] - Int(px[i * 4 + 2])))
    }

    // 3. 外の紙をたどる。型の奥（ふちから core より内がわ）には入らない。線（wall 以上に暗い所）で止まる
    let wall: Float = 24, noise: Float = 6, core: Float = 12, margin: Float = 16
    let inside = mask.map { $0 > 0.5 }
    let depth = chamfer(inside, w, h)               // 型の中から、型の外までの距離
    let reach = chamfer(inside.map { !$0 }, w, h)   // 型の外から、型までの距離
    var open = [Bool](repeating: false, count: n)
    var queue = [Int]()
    queue.reserveCapacity(n / 2)
    var lax = [Bool](repeating: false, count: n)
    for poly in clear {
        let path = CGMutablePath()
        path.addLines(between: poly)
        path.closeSubpath()
        let box = path.boundingBox.intersection(CGRect(x: 0, y: 0, width: w, height: h))
        for y in Int(box.minY)..<Int(box.maxY) { for x in Int(box.minX)..<Int(box.maxX) where path.contains(CGPoint(x: x, y: y)) { lax[y * w + x] = true } }
    }
    // 型の外では、うすい印（紙のしみ・JPEG のさざ波）もたどってよい。描かれた線はもっと暗いので止まる
    func passable(_ i: Int) -> Bool {
        if lax[i] { return dark[i] < 90 }
        return depth[i] <= core && (dark[i] < wall || (mask[i] < 0.5 && dark[i] < 2.5 * wall))
    }
    for i in 0..<n where mask[i] < 0.02 && passable(i) { open[i] = true; queue.append(i) }
    var head = 0
    while head < queue.count {
        let i = queue[head]; head += 1
        let x = i % w
        for j in [x > 0 ? i - 1 : -1, x < w - 1 ? i + 1 : -1, i - w, i + w] where j >= 0 && j < n && !open[j] {
            if passable(j) { open[j] = true; queue.append(j) }
        }
    }

    // 4. 残す所は、からだにつながっている所だけ（ふちの外に浮いた紙のしみは、たどれなくても捨てる）
    var body = [Bool](repeating: false, count: n)
    queue.removeAll(keepingCapacity: true)
    for i in 0..<n where depth[i] > 2 && !open[i] { body[i] = true; queue.append(i) }
    head = 0
    while head < queue.count {
        let i = queue[head]; head += 1
        let x = i % w, y = i / w
        for dy in -1...1 {
            for dx in -1...1 where dx != 0 || dy != 0 {
                let nx = x + dx, ny = y + dy
                if nx < 0 || ny < 0 || nx >= w || ny >= h { continue }
                let j = ny * w + nx
                if !body[j] && !open[j] && reach[j] <= margin { body[j] = true; queue.append(j) }
            }
        }
    }
    let near = chamfer(body.map { !$0 }, w, h)   // からだまでの距離
    let shore = chamfer(open.map { !$0 }, w, h)  // たどれた紙までの距離（線のふちの幅）

    // 5. 透け具合：からだのすぐ外のたどれた所と、線の外がわのふちは「暗さ ÷ 近くの線の暗さ」。からだの中は不透明
    let ink = spread(dark, w, h, 3)
    var out = [UInt8](repeating: 0, count: n * 4)
    for i in 0..<n {
        var a: Float = 0
        if body[i] {
            a = 1
            // 線の外がわ2px（とげの根元に閉じこめられた紙の粒もここで透ける）。線そのものは暗いので残る
            if shore[i] <= 2 && dark[i] < 0.8 * ink[i] { a = min(1, max(0, (dark[i] - noise) / max(ink[i] - noise, 1))) }
        } else if open[i] && near[i] <= 2 {
            a = min(1, max(0, (dark[i] - noise) / max(ink[i] - noise, 1)))
        }
        if a <= 0 { continue }
        let k = max(a, 0.25)   // 紙の色を引く（薄すぎる所は割り増ししない）
        for c in 0..<3 {
            let v = Float(paper[c]) + (Float(px[i * 4 + c]) - Float(paper[c])) / k
            out[i * 4 + c] = UInt8(max(0, min(255, v)) * a + 0.5)
        }
        out[i * 4 + 3] = UInt8(a * 255 + 0.5)
    }
    let img = CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: srgb,
                      bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                      provider: CGDataProvider(data: Data(out) as CFData)!, decode: nil, shouldInterpolate: true, intent: .defaultIntent)!
    return NSImage(cgImage: img, size: NSSize(width: w, height: h))
}

/// 型の中の各点から、いちばん近い型の外の点までの距離（px）。外の点は 0
func chamfer(_ inside: [Bool], _ w: Int, _ h: Int) -> [Float] {
    var d = inside.map { $0 ? Float(1e6) : 0 }
    let diag: Float = 1.4142
    for y in 0..<h {
        for x in 0..<w {
            let i = y * w + x
            if d[i] == 0 { continue }
            var v = d[i]
            if x > 0 { v = min(v, d[i - 1] + 1) }
            if y > 0 {
                v = min(v, d[i - w] + 1)
                if x > 0 { v = min(v, d[i - w - 1] + diag) }
                if x < w - 1 { v = min(v, d[i - w + 1] + diag) }
            }
            d[i] = v
        }
    }
    for y in stride(from: h - 1, through: 0, by: -1) {
        for x in stride(from: w - 1, through: 0, by: -1) {
            let i = y * w + x
            if d[i] == 0 { continue }
            var v = d[i]
            if x < w - 1 { v = min(v, d[i + 1] + 1) }
            if y < h - 1 {
                v = min(v, d[i + w] + 1)
                if x < w - 1 { v = min(v, d[i + w + 1] + diag) }
                if x > 0 { v = min(v, d[i + w - 1] + diag) }
            }
            d[i] = v
        }
    }
    return d
}

/// まわり r px の中でいちばん大きな値（近くの線の暗さ）
func spread(_ v: [Float], _ w: Int, _ h: Int, _ r: Int) -> [Float] {
    var t = v, o = v
    for y in 0..<h { for x in 0..<w { var m: Float = 0; for k in max(0, x - r)...min(w - 1, x + r) { m = max(m, v[y * w + k]) }; t[y * w + x] = m } }
    for y in 0..<h { for x in 0..<w { var m: Float = 0; for k in max(0, y - r)...min(h - 1, y + r) { m = max(m, t[k * w + x]) }; o[y * w + x] = m } }
    return o
}

// MARK: - 案

enum Look: CaseIterable { case day, night, tinted }

/// 地の色と光。上から下へのごく弱いグラデーションに、やわらかい光をひとつ
struct Ground {
    var top: UInt32, bottom: UInt32
    var light: UInt32, lightAt: UnitPoint, lightOpacity: Double, lightRadius: CGFloat
}

struct Plan {
    let key: String
    let file: String          // art/grok の中の絵
    let focus: CGPoint        // 絵の上の点（両目のまん中など）
    let at: CGPoint           // その点が来る、アイコンの上の場所（1024 の上）
    let scale: CGFloat
    var fade: ClosedRange<CGFloat>? = nil   // この y の幅で、下の縁へ向けて地に溶かす
    var clear: [[CGPoint]] = []             // 切り抜きで抜く所（cutout の clear）
    let day: Ground
    let night: Ground

    static let all: [Plan] = [
        // a：とろび1匹。両目のまん中をほぼ中心に。背のとげと胸の白が、ふちの形で読める大きさ
        Plan(key: "a", file: "torobi.jpg", focus: CGPoint(x: 950, y: 356), at: CGPoint(x: 540, y: 500), scale: 1.2,
             day: Ground(top: 0xF5F1E9, bottom: 0xE6DED1, light: 0xFFFDF8, lightAt: UnitPoint(x: 0.42, y: 0.3), lightOpacity: 0.9, lightRadius: 560),
             night: Ground(top: 0x1C1F27, bottom: 0x0D0F13, light: 0xF1DDA8, lightAt: UnitPoint(x: 0.5, y: 0.32), lightOpacity: 0.16, lightRadius: 520)),
        // b：おるすばんの3匹の寝顔。頬を寄せた3つの顔が横一列に入る寄り。クッションは切り抜きで抜く（clear）
        Plan(key: "b", file: "orusuban.jpg", focus: CGPoint(x: 905, y: 360), at: CGPoint(x: 512, y: 732), scale: 1.3,
             clear: [[CGPoint(x: 670, y: 512), CGPoint(x: 805, y: 512), CGPoint(x: 795, y: 600), CGPoint(x: 690, y: 600)]],
             day: Ground(top: 0xF5F1E9, bottom: 0xE6DED1, light: 0xFFFDF8, lightAt: UnitPoint(x: 0.5, y: 0.2), lightOpacity: 0.9, lightRadius: 620),
             night: Ground(top: 0x1C1F27, bottom: 0x0D0F13, light: 0xF3EFD9, lightAt: UnitPoint(x: 0.5, y: 0.18), lightOpacity: 0.16, lightRadius: 560)),
        // c：かすれが下の縁から顔をのぞかせる。大きな黒い目が、いちばん小さくても読める
        Plan(key: "c", file: "kasure.jpg", focus: CGPoint(x: 415, y: 497), at: CGPoint(x: 512, y: 560), scale: 1.3,
             day: Ground(top: 0xF5F1E9, bottom: 0xE6DED1, light: 0xFFFDF8, lightAt: UnitPoint(x: 0.5, y: 0.3), lightOpacity: 0.9, lightRadius: 560),
             night: Ground(top: 0x1C1F27, bottom: 0x0D0F13, light: 0xF3EFD9, lightAt: UnitPoint(x: 0.5, y: 0.32), lightOpacity: 0.14, lightRadius: 520)),
    ]
    static func named(_ key: String) -> Plan {
        guard let p = all.first(where: { $0.key == key }) else { fatalError("案は a・b・c のどれか: \(key)") }
        return p
    }
}

/// 全体にかける細かい粒（地にだけ。子の上には乗せない）
struct Grain: View {
    var body: some View {
        Canvas { ctx, size in
            var rng = LCG(seed: 1212)
            for _ in 0..<12000 {
                let x = rng.next() * size.width, y = rng.next() * size.height, d = 0.7 + rng.next() * 1.4
                let c: Color = rng.next() < 0.5 ? .white : .black
                ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)), with: .color(c.opacity(0.015 + rng.next() * 0.03)))
            }
        }
    }
}

struct LCG {
    var s: UInt64
    init(seed: UInt64) { s = seed }
    mutating func next() -> CGFloat {
        s = s &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat(s >> 11) / CGFloat(UInt64(1) << 53)
    }
}

// MARK: - アイコン

struct IconArt: View {
    let plan: Plan
    let look: Look
    let art: NSImage

    var body: some View {
        ZStack {
            backdrop
            figure
        }
        .frame(width: 1024, height: 1024)
        .compositingGroup()
    }

    @ViewBuilder var backdrop: some View {
        if look == .tinted {
            Color.black   // 色付き：黒い地に灰色の子。色は iOS がかける
        } else {
            let g = look == .day ? plan.day : plan.night
            ZStack {
                LinearGradient(colors: [Color(hex: g.top), Color(hex: g.bottom)], startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [Color(hex: g.light).opacity(g.lightOpacity), Color(hex: g.light).opacity(0)],
                               center: g.lightAt, startRadius: 0, endRadius: g.lightRadius)
                Grain()
            }
        }
    }

    var figure: some View {
        let w = art.size.width, h = art.size.height, s = plan.scale
        return ZStack {
            Image(nsImage: art).resizable().interpolation(.high)
                .frame(width: w * s, height: h * s)
                .position(x: plan.at.x + (w / 2 - plan.focus.x) * s, y: plan.at.y + (h / 2 - plan.focus.y) * s)
        }
        .frame(width: 1024, height: 1024)
        .mask {
            if let f = plan.fade {
                LinearGradient(stops: [.init(color: .black, location: f.lowerBound / 1024), .init(color: .clear, location: f.upperBound / 1024)],
                               startPoint: .top, endPoint: .bottom)
            } else {
                Color.black
            }
        }
        .grayscale(look == .tinted ? 1 : 0)
    }
}

// MARK: - 見本

/// 3案を、ホーム画面の大きさ（180・120・58px）に縮め、角を丸めて並べる。
/// 上から：明るい壁紙に昼の版、暗い壁紙に夜の版、暗い壁紙に色付きの版（琥珀色をかけた見え方）。選んだ案に印
struct Proof: View {
    let icons: [[NSImage]]   // 案ごとに [昼, 夜, 色付き]
    let keys: [String]
    let pick: String

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 48) {
                ForEach(keys.indices, id: \.self) { i in
                    HStack(spacing: 14) {
                        Text(keys[i].uppercased()).font(.system(size: 34, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color(hex: 0x1E1F24))
                        if keys[i] == pick {
                            Text("採用").font(.system(size: 20, weight: .semibold)).foregroundStyle(.white)
                                .padding(.horizontal, 12).padding(.vertical, 4).background(Capsule().fill(Color(hex: 0xC8553D)))
                        }
                    }
                    .frame(width: 400, alignment: .leading)
                }
            }
            .padding(.horizontal, 44).padding(.top, 34).padding(.bottom, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(hex: 0xD9E0E8))
            row(Color(hex: 0xD9E0E8), 0)
            row(Color(hex: 0x15171C), 1)
            row(Color(hex: 0x15171C), 2, tint: Color(hex: 0xF2C66D))
        }
    }

    func row(_ bg: Color, _ look: Int, tint: Color? = nil) -> some View {
        HStack(alignment: .top, spacing: 48) {
            ForEach(icons.indices, id: \.self) { i in
                VStack(alignment: .leading, spacing: 20) {
                    tile(icons[i][look], 300, tint)
                    HStack(alignment: .bottom, spacing: 20) { tile(icons[i][look], 180, tint); tile(icons[i][look], 120, tint); tile(icons[i][look], 58, tint) }
                }
                .frame(width: 400, alignment: .leading)
            }
        }
        .padding(44).background(bg)
    }

    func tile(_ img: NSImage, _ s: CGFloat, _ tint: Color?) -> some View {
        Image(nsImage: img).resizable().interpolation(.high).frame(width: s, height: s)
            .colorMultiply(tint ?? .white)
            .clipShape(RoundedRectangle(cornerRadius: s * 0.2237, style: .continuous))
    }
}

struct Sheet: View {
    var body: some View {
        VStack(spacing: 20) {
            ForEach([Mood.comfy, .sleepy, .cold, .hot, .unknown], id: \.self) { m in
                HStack(spacing: 20) { ForEach(Species.allCases) { CritterArt(species: $0, mood: m, s: 200).frame(width: 200, height: 200) } }
            }
        }
        .padding(30).background(Palette.sky)
    }
}

extension Mood: Hashable {}

@MainActor func write<V: View>(_ v: V, scale: CGFloat, to path: String, opaque: Bool) {
    let r = ImageRenderer(content: v)
    r.scale = scale
    r.isOpaque = opaque
    guard let cg = r.cgImage else { fatalError("描けなかった") }
    let rep = NSBitmapImageRep(cgImage: cg)
    let data = path.hasSuffix(".jpg") ? rep.representation(using: .jpeg, properties: [.compressionFactor: 0.9])
                                      : rep.representation(using: .png, properties: [:])
    try! data!.write(to: URL(fileURLWithPath: path))
    print("書いた:", path, cg.width, "x", cg.height)
}

/// 案の3枚（昼・夜・色付き）を描く。切り抜きは1度だけ
@MainActor func render(_ plan: Plan, art dir: String) -> [NSImage] {
    let art = cutout(dir + "/" + plan.file, clear: plan.clear)
    return Look.allCases.map { look in
        let r = ImageRenderer(content: IconArt(plan: plan, look: look, art: art))
        r.scale = 1
        r.isOpaque = true
        guard let cg = r.cgImage else { fatalError("描けなかった") }
        return NSImage(cgImage: cg, size: NSSize(width: 1024, height: 1024))
    }
}

let args = CommandLine.arguments
MainActor.assumeIsolated {
    switch args.dropFirst().first {
    case "icon" where args.count == 5:
        let plan = Plan.named(args[2]), dir = args[4]
        let art = cutout(args[3] + "/" + plan.file, clear: plan.clear)
        write(IconArt(plan: plan, look: .day, art: art), scale: 1, to: dir + "/icon-1024.png", opaque: true)
        write(IconArt(plan: plan, look: .night, art: art), scale: 1, to: dir + "/icon-1024-dark.png", opaque: true)
        write(IconArt(plan: plan, look: .tinted, art: art), scale: 1, to: dir + "/icon-1024-tinted.png", opaque: true)
    case "proof" where args.count == 5:
        _ = Plan.named(args[3])
        let icons = Plan.all.map { render($0, art: args[2]) }
        write(Proof(icons: icons, keys: Plan.all.map(\.key), pick: args[3]), scale: 1, to: args[4], opaque: true)
    case "cut" where args.count == 4:   // 切り抜きだけ（ふちの確かめ用）
        let img = cutout(args[2])
        let rep = NSBitmapImageRep(cgImage: img.cgImage(forProposedRect: nil, context: nil, hints: nil)!)
        try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[3]))
    case "sheet" where args.count == 3:
        write(Sheet(), scale: 1, to: args[2], opaque: true)
    default:
        print("使い方: icon <案 a|b|c> <絵のフォルダ> <AppIcon のフォルダ> | proof <絵のフォルダ> <選んだ案> <out.png|.jpg> | cut <in.jpg> <out.png> | sheet <out.png>")
    }
}
