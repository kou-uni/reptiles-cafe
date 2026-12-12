import SwiftUI

/// 1匹の札（カード）。箔の縁、色の地にうろこ、まんなかに本人、下に今日のこと。
/// 傾けると箔の虹と照り返しが動く。星は「ふつうのうんち」が続いた回数で増える
struct CritterCard: View {
    var animal: Animal
    var mood: Mood
    var reaction: Reaction?
    var tilt: CGSize
    var width: CGFloat = 262
    var hop = 0

    var body: some View {
        let sp = animal.kind
        let h = width * 1.4
        let r = width * 0.075
        ZStack {
            RoundedRectangle(cornerRadius: r, style: .continuous).fill(Palette.outline)
                .offset(y: 6)
            Foil(tilt: tilt, strength: foilStrength)
                .clipShape(RoundedRectangle(cornerRadius: r, style: .continuous))
            VStack(spacing: 0) {
                header(sp)
                art(sp)
                footer
            }
            .padding(width * 0.035)
            .background(Color.white, in: RoundedRectangle(cornerRadius: r * 0.7, style: .continuous))
            .padding(width * 0.04)
            Glare(tilt: tilt)
                .clipShape(RoundedRectangle(cornerRadius: r, style: .continuous))
            RoundedRectangle(cornerRadius: r, style: .continuous).strokeBorder(Palette.outline, lineWidth: 2.5)
        }
        .frame(width: width, height: h)
        .rotation3DEffect(.degrees(Double(tilt.width)), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
        .rotation3DEffect(.degrees(Double(-tilt.height)), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(animal.name)の札。\(feedText)。\(poopText)")
    }

    private func header(_ sp: Species) -> some View {
        HStack(spacing: 6) {
            Text(animal.name).font(Fonts.name(width * 0.1)).foregroundStyle(Palette.ink)
                .padding(Fonts.trim(width * 0.1))
            Text(sp.kind).font(Fonts.label(width * 0.045)).foregroundStyle(Palette.inkSoft)
                .padding(.top, 4)
            Spacer(minLength: 0)
            ElementBadge(species: sp, size: width * 0.11)
        }
        .padding(.horizontal, 6)
        .padding(.top, 2).padding(.bottom, 6)
    }

    private func art(_ sp: Species) -> some View {
        let shape = RoundedRectangle(cornerRadius: width * 0.04, style: .continuous)
        return ZStack {
            LinearGradient(colors: sp.cardColors, startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [.white.opacity(0.55), .white.opacity(0)], center: .init(x: 0.5, y: 0.62),
                           startRadius: 0, endRadius: width * 0.42)
            ScalePattern(opacity: 0.16, cell: width * 0.09)
            Ellipse().fill(Color.black.opacity(0.16))
                .frame(width: width * 0.5, height: width * 0.07)
                .offset(y: width * 0.34)
            Critter(species: sp, mood: mood, size: width * 0.72, reaction: reaction)
                .keyframeAnimator(initialValue: CGFloat(0), trigger: hop) { v, y in v.offset(y: y) } keyframes: { _ in
                    KeyframeTrack {
                        SpringKeyframe(-26, duration: 0.18)
                        SpringKeyframe(0, duration: 0.42, spring: .bouncy(extraBounce: 0.25))
                    }
                }
                .offset(y: width * 0.06)
            VStack {
                HStack {
                    Text(String(format: "No.%03d", sp.number))
                        .font(Fonts.label(width * 0.04)).foregroundStyle(.white.opacity(0.9))
                    Spacer()
                }
                Spacer()
            }
            .padding(8)
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(Palette.ink.opacity(0.85), lineWidth: 2))
        .frame(height: width * 0.86)
    }

    private var footer: some View {
        HStack(spacing: 6) {
            StatChip(system: "leaf.fill", color: Palette.go, text: feedText)
            StatChip(system: "sparkles", color: Palette.lamp, text: poopText)
        }
        .padding(.top, 8)
        .padding(.horizontal, 2)
    }

    private var feedText: String {
        guard let f = animal.lastFeed else { return "ごはん ー" }
        return "ごはん \(f.dayLabel)"
    }

    private var poopText: String {
        let n = animal.streak ?? 0
        return n > 0 ? "ふつう \(n)回" : "うんち ー"
    }

    private var foilStrength: Double { min(1, Double(RarityStars.tier(animal.streak ?? 0)) / 3 + 0.5) }
}

extension RarityStars {
    /// 格：ふつうのうんちの連続 3・5・10・20 で星が1つずつ増える
    static func tier(_ streak: Int) -> Int { [3, 5, 10, 20].filter { streak >= $0 }.count }
}

/// 属性の札：火・墨・朧。丸い色の板に白い縁取りの字
struct ElementBadge: View {
    var species: Species
    var size: CGFloat = 28
    var body: some View {
        ZStack {
            Circle().fill(Palette.outline).offset(y: size * 0.06)
            Circle().fill(LinearGradient(colors: species.cardColors, startPoint: .top, endPoint: .bottom))
            Circle().strokeBorder(Palette.outline, lineWidth: 2)
            Circle().strokeBorder(.white.opacity(0.7), lineWidth: 1.5).padding(3)
            GameText(species.seal, size: size * 0.5, width: size * 0.06, drop: size * 0.04)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// 札の下の小さな事実
struct StatChip: View {
    var system: String
    var color: Color
    var text: String
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: system).font(.system(size: 11, weight: .heavy)).foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(color, in: Circle())
                .overlay(Circle().strokeBorder(Palette.ink, lineWidth: 1.5))
            Text(text).font(Fonts.label(12)).foregroundStyle(Palette.ink)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .padding(.leading, 3).padding(.trailing, 9).padding(.vertical, 3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.sky, in: Capsule())
    }
}
