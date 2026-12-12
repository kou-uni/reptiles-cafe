// アプリの絵を描き出す（macOS で、アプリと同じ Critter.swift / Theme.swift から）。make-icon.sh から使う
//   icon  <out.png>   アイコン 1024px（透けなし）
//   sheet <out.png>   子たちの顔の一覧（見た目の確認用）
import AppKit
import SwiftUI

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

/// とろびが、ラテのカップから顔を出している
struct AppIconArt: View {
    let cup = Color(hex: 0xFFFDF8), inner = Color(hex: 0xEDE4D6), foam = Color(hex: 0xE9C79C), saucer = Color(hex: 0xEDE4D6)
    let rimY: CGFloat = 575, rimW: CGFloat = 740, rimH: CGFloat = 150
    var body: some View {
        ZStack {
            Palette.dawn
            // 湯気
            Steam().stroke(.white, style: StrokeStyle(lineWidth: 30, lineCap: .round)).frame(width: 70, height: 190).position(x: 196, y: 330)
            Steam().stroke(.white.opacity(0.85), style: StrokeStyle(lineWidth: 26, lineCap: .round)).frame(width: 60, height: 150).position(x: 830, y: 290)
            // 受け皿
            Ellipse().fill(saucer).frame(width: 840, height: 120).position(x: 512, y: 892)
            Ellipse().fill(cup).frame(width: 800, height: 92).position(x: 512, y: 880)
            // 取っ手
            Circle().stroke(cup, lineWidth: 54).frame(width: 196, height: 196).position(x: 852, y: 700)
            // カップの内側とラテの泡
            Ellipse().fill(inner).frame(width: rimW, height: rimH).position(x: 512, y: rimY)
            Ellipse().fill(foam).frame(width: rimW - 56, height: rimH - 40).position(x: 512, y: rimY + 8)
            // とろび（泡に沈んでいる）
            CritterArt(species: .bearded, mood: .comfy, s: 520).frame(width: 520, height: 520).position(x: 512, y: 462)
            // 胴（前）
            CupFront(rimHeight: rimH).fill(cup).frame(width: rimW, height: 300).position(x: 512, y: rimY + 150)
            // ふちに掛けた前足
            ForEach([-1.0, 1.0], id: \.self) { side in
                ZStack {
                    Ellipse().fill(Species.bearded.body).frame(width: 100, height: 64)
                    HStack(spacing: 11) { ForEach(0..<3, id: \.self) { _ in Capsule().fill(Species.bearded.shade).frame(width: 9, height: 22) } }
                        .offset(y: 9)
                }
                .position(x: 512 + side * 118, y: rimY + 68)
            }
            // カップのハート
            Image(systemName: "heart.fill").font(.system(size: 84)).foregroundStyle(Palette.blush).position(x: 512, y: 770)
        }
        .frame(width: 1024, height: 1024)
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
    case "icon": write(AppIconArt(), scale: 1, to: args[2], opaque: true)
    case "sheet": write(Sheet(), scale: 1, to: args[2], opaque: true)
    default: print("使い方: icon|sheet <out.png>")
    }
}
