// アプリの絵を描き出す（macOS で）。make-icon.sh から使う
//   icon  <とろびの絵> <AppIcon のフォルダ>   アイコン 1024px を3枚：昼（icon-1024）・夜（-dark）・色付き用の白黒（-tinted）
//   proof <AppIcon のフォルダ> <out.png>      ホーム画面の大きさに縮め、角を丸めた見本（確認用）
//   sheet <out.png>                         子たちの顔の一覧（見た目の確認用）
//
// アイコンは「とろびのラテ」。昼は和紙に朝の光、夜は墨の地に朧月。とろびは Grok の絵（art/grok/torobi.jpg）を
// Vision で切り抜いて使う。名前の三つ（火・墨・朧）が、夜の一枚にそろう。
import AppKit
import CoreImage
import SwiftUI
import Vision

// MARK: - 切り抜き

/// Grok の絵（白地）から主役だけを透かして取り出す。型を少し内側へ寄せ、白いにじみを残さない
func cutout(_ path: String) -> NSImage {
    guard let src = NSImage(contentsOfFile: path),
          let cg = src.cgImage(forProposedRect: nil, context: nil, hints: nil) else { fatalError("絵が読めない: \(path)") }
    let handler = VNImageRequestHandler(cgImage: cg)
    let req = VNGenerateForegroundInstanceMaskRequest()
    try! handler.perform([req])
    guard let obs = req.results?.first,
          let buf = try? obs.generateScaledMaskForImage(forInstances: obs.allInstances, from: handler) else { fatalError("主役が見つからない: \(path)") }
    let img = CIImage(cgImage: cg)
    let mask = CIImage(cvPixelBuffer: buf)
        .applyingFilter("CIMorphologyMinimum", parameters: ["inputRadius": 2.0])
        .applyingFilter("CIGaussianBlur", parameters: ["inputRadius": 1.0])
        .cropped(to: img.extent)
    let out = img.applyingFilter("CIBlendWithMask", parameters: [
        kCIInputBackgroundImageKey: CIImage(color: .clear).cropped(to: img.extent),
        kCIInputMaskImageKey: mask])
    guard let res = CIContext().createCGImage(out, from: img.extent) else { fatalError("切り抜けない") }
    return NSImage(cgImage: res, size: NSSize(width: res.width, height: res.height))
}

// MARK: - 形

struct Steam: Shape {   // ゆらゆらの湯気1本
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.maxY))
        p.addCurve(to: CGPoint(x: r.midX, y: r.midY), control1: CGPoint(x: r.minX, y: r.maxY - r.height * 0.15),
                   control2: CGPoint(x: r.minX, y: r.midY + r.height * 0.15))
        p.addCurve(to: CGPoint(x: r.midX, y: r.minY), control1: CGPoint(x: r.maxX, y: r.midY - r.height * 0.15),
                   control2: CGPoint(x: r.maxX, y: r.minY + r.height * 0.15))
        return p
    }
}

/// カップの胴（前）。上の辺は、ふちの楕円の手前半分
struct CupFront: Shape {
    var rimHeight: CGFloat
    func path(in r: CGRect) -> Path {
        var p = Path()
        let ry = rimHeight / 2, foot = r.width * 0.27
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addCurve(to: CGPoint(x: r.maxX, y: r.minY),
                   control1: CGPoint(x: r.minX, y: r.minY + ry * 1.33), control2: CGPoint(x: r.maxX, y: r.minY + ry * 1.33))
        // 胴は椀の形（脇から底へ、なめらかにすぼめる）
        p.addCurve(to: CGPoint(x: r.midX + foot, y: r.maxY),
                   control1: CGPoint(x: r.maxX - r.width * 0.01, y: r.minY + r.height * 0.62),
                   control2: CGPoint(x: r.maxX - r.width * 0.07, y: r.maxY))
        p.addLine(to: CGPoint(x: r.midX - foot, y: r.maxY))
        p.addCurve(to: CGPoint(x: r.minX, y: r.minY),
                   control1: CGPoint(x: r.minX + r.width * 0.07, y: r.maxY),
                   control2: CGPoint(x: r.minX + r.width * 0.01, y: r.minY + r.height * 0.62))
        p.closeSubpath()
        return p
    }
}

/// ふちの手前の弧（胴の上の辺と同じ線）。drop で下へずらすと、胴に回る帯になる
struct FrontArc: Shape {
    var rimHeight: CGFloat
    var drop: CGFloat = 0
    var inset: CGFloat = 0
    func path(in r: CGRect) -> Path {
        var p = Path()
        let ry = rimHeight / 2, y = r.minY + drop
        p.move(to: CGPoint(x: r.minX + inset, y: y))
        p.addCurve(to: CGPoint(x: r.maxX - inset, y: y),
                   control1: CGPoint(x: r.minX + inset, y: y + ry * 1.33), control2: CGPoint(x: r.maxX - inset, y: y + ry * 1.33))
        return p
    }
}

/// 泡の線より上だけを残す型。からだの前は下へふくらむ弧で回る（からだは筒、泡はその前で輪になる）
struct AboveFoam: Shape {
    var y: CGFloat, x: CGFloat, w: CGFloat, dip: CGFloat
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: y))
        p.addLine(to: CGPoint(x: x + w / 2, y: y))
        p.addQuadCurve(to: CGPoint(x: x - w / 2, y: y), control: CGPoint(x: x, y: y + dip * 2))
        p.addLine(to: CGPoint(x: r.minX, y: y))
        p.closeSubpath()
        return p
    }
}

/// からだのまわりに寄る泡（AboveFoam の弧だけ）
struct FoamCollar: Shape {
    var y: CGFloat, x: CGFloat, w: CGFloat, dip: CGFloat
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: x + w / 2, y: y))
        p.addQuadCurve(to: CGPoint(x: x - w / 2, y: y), control: CGPoint(x: x, y: y + dip * 2))
        return p
    }
}

/// 和紙のすき目（地にだけ敷く。器やとろびの上に繊維が乗ると、傷に見える）
struct Paper: View {
    let night: Bool
    var body: some View {
        Canvas { ctx, size in
            var rng = LCG(seed: 20261212)
            let fiber = night ? Color.white : Color(hex: 0x8A7558)
            for _ in 0..<320 {
                let x = rng.next() * size.width, y = rng.next() * size.height
                let len = 18 + rng.next() * 80, a = rng.next() * .pi * 2, bend = (rng.next() - 0.5) * 0.9
                var p = Path()
                p.move(to: CGPoint(x: x, y: y))
                p.addQuadCurve(to: CGPoint(x: x + cos(a) * len, y: y + sin(a) * len),
                               control: CGPoint(x: x + cos(a + bend) * len * 0.5, y: y + sin(a + bend) * len * 0.5))
                ctx.stroke(p, with: .color(fiber.opacity((night ? 0.025 : 0.05) + rng.next() * 0.04)), lineWidth: 0.7 + rng.next() * 0.9)
            }
        }
    }
}

/// 全体にかける細かい粒（絵と器と地を、一枚の紙にそろえる）
struct Grain: View {
    var body: some View {
        Canvas { ctx, size in
            var rng = LCG(seed: 1212)
            for _ in 0..<12000 {
                let x = rng.next() * size.width, y = rng.next() * size.height, d = 0.7 + rng.next() * 1.4
                let c: Color = rng.next() < 0.5 ? .white : .black
                ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)), with: .color(c.opacity(0.02 + rng.next() * 0.04)))
            }
        }
    }
}

/// からだのまわりの泡の粒
struct Bubbles: View {
    var y: CGFloat, x: CGFloat, w: CGFloat, dip: CGFloat, color: Color
    var body: some View {
        Canvas { ctx, _ in
            var rng = LCG(seed: 7)
            for _ in 0..<46 {
                let t = rng.next()   // 弧の上の位置
                let px = x + w / 2 - w * t + (rng.next() - 0.5) * 10
                let py = y + 4 * dip * t * (1 - t) + (rng.next() - 0.3) * 22
                let d = 2.5 + pow(rng.next(), 2) * 9
                ctx.fill(Path(ellipseIn: CGRect(x: px - d / 2, y: py - d / 2, width: d, height: d)), with: .color(color.opacity(0.5 + rng.next() * 0.4)))
                ctx.stroke(Path(ellipseIn: CGRect(x: px - d / 2, y: py - d / 2, width: d, height: d)), with: .color(.white.opacity(0.35)), lineWidth: 0.8)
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

/// とろびが、ラテのカップから顔を出している。night で墨の地に朧月、tinted で色付き用の白黒
struct IconArt: View {
    let torobi: NSImage
    var night = false
    var tinted = false

    // 1024 の上の置き場
    let rimY: CGFloat = 630, rimW: CGFloat = 690, rimH: CGFloat = 150, cupH: CGFloat = 245
    var foamY: CGFloat { rimY + 12 }
    // とろびの絵（1408px 四方）で、泡の線に来るところ（胸の下・からだの真ん中）と、縮め方
    let anchor = CGPoint(x: 828, y: 715), scale: CGFloat = 0.88
    let bodyW: CGFloat = 440, dip: CGFloat = 22
    var base: CGFloat { rimY + cupH }   // 器の足

    var dark: Bool { night || tinted }
    // 器（白磁）
    var lit: Color { dark ? Color(hex: 0xF4EFE5) : .white }
    var mid: Color { dark ? Color(hex: 0xDCD5C9) : Color(hex: 0xF6F1E8) }
    var shade: Color { dark ? Color(hex: 0x8F8A84) : Color(hex: 0xD6CDBF) }
    var deep: Color { dark ? Color(hex: 0x5E5B59) : Color(hex: 0xB9AE9E) }
    var indigo: Color { dark ? Color(hex: 0x6F8FB0) : Color(hex: 0x3E5F80) }   // 染付の藍
    // ラテ
    var foamHi: Color { dark ? Color(hex: 0xE8CDA6) : Color(hex: 0xF2DDBD) }
    var foamLo: Color { dark ? Color(hex: 0xB8885A) : Color(hex: 0xD6A672) }

    var body: some View {
        ZStack {
            backdrop
            Paper(night: dark)
            counter
            steam
            saucer
            handle
            rimAndLatte
            critter
            cupFront
            Grain()
        }
        .frame(width: 1024, height: 1024)
        .compositingGroup()
        .grayscale(tinted ? 1 : 0)
    }

    @ViewBuilder var backdrop: some View {
        if dark {
            ZStack {
                if tinted { Color.black } else {
                    LinearGradient(colors: [Color(hex: 0x272B36), Color(hex: 0x0E1015)], startPoint: .top, endPoint: .bottom)
                }
                // 朧月：とろびの頭の後ろで、かすむ
                RadialGradient(colors: [Palette.moon.opacity(0.30), Palette.moon.opacity(0.07), .clear],
                               center: UnitPoint(x: 0.6, y: 0.31), startRadius: 0, endRadius: 480)
                Circle().fill(Palette.moon.opacity(0.18)).frame(width: 360, height: 360).position(x: 618, y: 318).blur(radius: 28)
            }
        } else {
            ZStack {
                LinearGradient(colors: [Color(hex: 0xF5EFE4), Color(hex: 0xE0D0B8)], startPoint: .top, endPoint: .bottom)
                // 朝の光（左上から）
                RadialGradient(colors: [Color(hex: 0xFFFBF3), Color(hex: 0xFFFBF3).opacity(0)],
                               center: UnitPoint(x: 0.3, y: 0.16), startRadius: 0, endRadius: 640)
                RadialGradient(colors: [.clear, Color(hex: 0x7A6448).opacity(0.16)], center: .center, startRadius: 420, endRadius: 780)
            }
        }
    }

    /// 喫茶のカウンター（器の白が地に溶けないよう、下に木の面を敷く）
    var counter: some View {
        let top = base - 52
        return ZStack {
            Rectangle().fill(LinearGradient(colors: dark ? [Color(hex: 0x2E2924), Color(hex: 0x15120F)] : [Color(hex: 0xD2B999), Color(hex: 0xA98563)],
                                            startPoint: .top, endPoint: .bottom))
                .frame(width: 1024, height: 1024 - top).position(x: 512, y: top + (1024 - top) / 2)
            // 天板の手前のふち（光を受ける）
            Rectangle().fill(Color.white.opacity(dark ? 0.06 : 0.35)).frame(width: 1024, height: 3).position(x: 512, y: top + 1).blur(radius: 1)
        }
        .opacity(tinted ? 0 : 1)
    }

    var steam: some View {
        let c: Color = .white
        let fade = LinearGradient(stops: [.init(color: c.opacity(0), location: 0), .init(color: c.opacity(dark ? 0.55 : 0.95), location: 0.55),
                                          .init(color: c.opacity(0), location: 1)], startPoint: .top, endPoint: .bottom)
        return ZStack {
            Steam().stroke(fade, style: StrokeStyle(lineWidth: 26, lineCap: .round)).frame(width: 84, height: 330).position(x: 300, y: 450)
            Steam().stroke(fade, style: StrokeStyle(lineWidth: 20, lineCap: .round)).frame(width: 64, height: 240)
                .scaleEffect(x: -1).position(x: 832, y: 470)
        }
        .blur(radius: dark ? 10 : 5)
        .shadow(color: dark ? .clear : Color(hex: 0x8C7556).opacity(0.28), radius: 12)
    }

    var saucer: some View {
        ZStack {
            Ellipse().fill(Color.black.opacity(dark ? 0.6 : 0.2)).frame(width: 840, height: 130).position(x: 524, y: base + 27).blur(radius: 24)
            Ellipse().fill(LinearGradient(colors: [shade, deep], startPoint: .top, endPoint: .bottom)).frame(width: 800, height: 126).position(x: 512, y: base + 1)
            Ellipse().fill(LinearGradient(colors: [lit, mid], startPoint: .leading, endPoint: .trailing)).frame(width: 768, height: 104).position(x: 512, y: base - 7)
            Ellipse().fill(shade.opacity(0.45)).frame(width: 450, height: 54).position(x: 512, y: base - 9).blur(radius: 5)
            // 器の足の影
            Ellipse().fill(Color.black.opacity(dark ? 0.5 : 0.22)).frame(width: 400, height: 34).position(x: 520, y: base - 4).blur(radius: 9)
        }
    }

    var handle: some View {
        ZStack {
            Circle().stroke(LinearGradient(colors: [mid, shade], startPoint: .top, endPoint: .bottom), lineWidth: 46).frame(width: 186, height: 186)
            Circle().trim(from: 0.62, to: 0.9).stroke(Color.white.opacity(dark ? 0.35 : 0.8), style: StrokeStyle(lineWidth: 7, lineCap: .round))
                .frame(width: 214, height: 214).blur(radius: 2)
        }
        .position(x: 850, y: rimY + 116)
    }

    var rimAndLatte: some View {
        let inner = CGSize(width: rimW - 34, height: rimH - 26)
        return ZStack {
            Ellipse().fill(lit).frame(width: rimW, height: rimH).position(x: 512, y: rimY)
            Ellipse().fill(LinearGradient(colors: [shade, mid], startPoint: .top, endPoint: .bottom))
                .frame(width: inner.width, height: inner.height).position(x: 512, y: rimY + 3)
            ZStack {
                Ellipse().fill(RadialGradient(colors: [foamHi, foamLo], center: UnitPoint(x: 0.42, y: 0.6), startRadius: 0, endRadius: 340))
                    .frame(width: rimW - 40, height: rimH - 38).position(x: 512, y: foamY)
                Ellipse().stroke(foamLo.opacity(0.9), lineWidth: 12).frame(width: rimW - 60, height: rimH - 52).position(x: 512, y: foamY).blur(radius: 4)
                // 泡のつや（左手前）
                Ellipse().fill(Color.white.opacity(dark ? 0.12 : 0.3)).frame(width: 220, height: 34).position(x: 330, y: foamY + 20).blur(radius: 10)
                // とろびが泡に落とす影
                Ellipse().fill(Color.black.opacity(dark ? 0.32 : 0.16)).frame(width: bodyW + 70, height: 70).position(x: 530, y: foamY + 2).blur(radius: 14)
            }
            .mask(Ellipse().frame(width: inner.width, height: inner.height).position(x: 512, y: rimY + 3))
        }
    }

    var critter: some View {
        let size = 1408 * scale
        let x0 = 512 - anchor.x * scale, y0 = foamY - anchor.y * scale
        return ZStack {
            Image(nsImage: torobi).resizable().interpolation(.high)
                .frame(width: size, height: size).position(x: x0 + size / 2, y: y0 + size / 2)
                .shadow(color: dark ? Palette.moon.opacity(0.5) : .clear, radius: 18)
                .mask(AboveFoam(y: foamY, x: 512, w: bodyW, dip: dip).blur(radius: 5))
            // からだのまわりに寄る泡（やわらかい輪と、細かい粒）
            FoamCollar(y: foamY + 2, x: 512, w: bodyW + 30, dip: dip + 2)
                .stroke(foamHi.opacity(0.85), style: StrokeStyle(lineWidth: 20, lineCap: .round)).blur(radius: 7)
            Bubbles(y: foamY + 2, x: 512, w: bodyW + 30, dip: dip + 2, color: foamHi)
        }
    }

    var cupFront: some View {
        ZStack {
            CupFront(rimHeight: rimH).fill(LinearGradient(stops: [.init(color: lit, location: 0), .init(color: mid, location: 0.42),
                                                                 .init(color: shade, location: 1)], startPoint: .leading, endPoint: .trailing))
            CupFront(rimHeight: rimH).fill(LinearGradient(colors: [.clear, deep.opacity(0.5)], startPoint: UnitPoint(x: 0.5, y: 0.35), endPoint: .bottom))
            // 染付の帯（藍の二本線）
            FrontArc(rimHeight: rimH, drop: 64, inset: 8).stroke(indigo.opacity(0.85), lineWidth: 8)
            FrontArc(rimHeight: rimH, drop: 84, inset: 14).stroke(indigo.opacity(0.6), lineWidth: 3)
            // 光の筋
            Capsule().fill(Color.white.opacity(dark ? 0.5 : 0.95)).frame(width: 24, height: 110).rotationEffect(.degrees(-9))
                .offset(x: -248, y: 6).blur(radius: 6)
            // ふちの厚み（手前）
            FrontArc(rimHeight: rimH).stroke(Color.white.opacity(dark ? 0.75 : 1), lineWidth: 6)
        }
        .frame(width: rimW, height: cupH)
        .position(x: 512, y: rimY + cupH / 2)
    }
}

// MARK: - 見本

/// ホーム画面の大きさ（180・120・60px）に縮め、角を丸めて並べる。上が明るい壁紙、下が暗い壁紙
struct Proof: View {
    let icons: [NSImage]
    var body: some View {
        VStack(spacing: 0) {
            row(Color(hex: 0xD9E0E8))
            row(Color(hex: 0x15171C))
        }
    }
    func row(_ bg: Color) -> some View {
        HStack(alignment: .bottom, spacing: 44) {
            ForEach(icons.indices, id: \.self) { i in
                VStack(alignment: .leading, spacing: 22) {
                    tile(icons[i], 320)
                    HStack(alignment: .bottom, spacing: 22) { tile(icons[i], 180); tile(icons[i], 120); tile(icons[i], 60) }
                }
            }
        }
        .padding(44).background(bg)
    }
    func tile(_ img: NSImage, _ s: CGFloat) -> some View {
        Image(nsImage: img).resizable().interpolation(.high).frame(width: s, height: s)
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
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
    print("書いた:", path, cg.width, "x", cg.height)
}

let args = CommandLine.arguments
MainActor.assumeIsolated {
    switch args.dropFirst().first {
    case "icon" where args.count == 4:
        let t = cutout(args[2]), dir = args[3]
        write(IconArt(torobi: t), scale: 1, to: dir + "/icon-1024.png", opaque: true)
        write(IconArt(torobi: t, night: true), scale: 1, to: dir + "/icon-1024-dark.png", opaque: true)
        write(IconArt(torobi: t, tinted: true), scale: 1, to: dir + "/icon-1024-tinted.png", opaque: true)
    case "proof" where args.count == 4:
        let icons = ["icon-1024", "icon-1024-dark", "icon-1024-tinted"].compactMap { NSImage(contentsOfFile: args[2] + "/\($0).png") }
        write(Proof(icons: icons), scale: 1, to: args[3], opaque: true)
    case "sheet" where args.count == 3:
        write(Sheet(), scale: 1, to: args[2], opaque: true)
    default:
        print("使い方: icon <とろびの絵> <AppIcon のフォルダ> | proof <AppIcon のフォルダ> <out.png> | sheet <out.png>")
    }
}
