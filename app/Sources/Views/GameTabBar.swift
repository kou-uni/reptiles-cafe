import SwiftUI

enum GameTab: String, CaseIterable {
    case nakama, nozoku, heya

    var title: String {
        switch self {
        case .nakama: "なかま"
        case .nozoku: "のぞく"
        case .heya: "へや"
        }
    }

    var icon: String {
        switch self {
        case .nakama: "rectangle.portrait.on.rectangle.portrait.angled.fill"
        case .nozoku: "video.fill"
        case .heya: "house.fill"
        }
    }

    var color: Color {
        switch self {
        case .nakama: Palette.ember
        case .nozoku: Palette.mark
        case .heya: Palette.go
        }
    }
}

/// 下のタブ。白い帯に3つ。いまの部屋は色の板が持ち上がる
struct GameTabBar: View {
    @Binding var tab: GameTab
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 6) {
            ForEach(GameTab.allCases, id: \.self) { t in
                Button { tab = t } label: {
                    VStack(spacing: 2) {
                        Image(systemName: t.icon)
                            .font(.system(size: tab == t ? 22 : 19, weight: .heavy))
                            .foregroundStyle(tab == t ? .white : Palette.inkSoft)
                            .shadow(color: tab == t ? Palette.ink.opacity(0.4) : .clear, radius: 0, x: 0, y: 2)
                            .frame(height: 26)
                        if tab == t {
                            GameText(t.title, size: 12, width: 2, drop: 1.5)
                        } else {
                            Text(t.title).font(Fonts.button(12)).foregroundStyle(Palette.inkSoft)
                                .padding(2)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 58)
                    .background {
                        if tab == t {
                            ZStack {
                                RoundedRectangle(cornerRadius: 18, style: .continuous).fill(t.color).brightness(-0.22).offset(y: 4)
                                RoundedRectangle(cornerRadius: 18, style: .continuous).fill(t.color)
                                RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Palette.outline, lineWidth: 2)
                            }
                            .matchedGeometryEffect(id: "tab", in: ns)
                            .offset(y: -6)
                        }
                    }
                    .offset(y: tab == t ? -6 : 0)
                }
                .buttonStyle(SquishStyle())
                .accessibilityLabel(t.title)
                .accessibilityAddTraits(tab == t ? .isSelected : [])
            }
        }
        .padding(.horizontal, 12).padding(.top, 12).padding(.bottom, 30)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                .fill(Palette.paper)
                .overlay(alignment: .top) {
                    UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                        .strokeBorder(Palette.line, lineWidth: 2)
                }
                .shadow(color: Palette.ink.opacity(0.08), radius: 0, x: 0, y: -3)
        }
        .sensoryFeedback(.selection, trigger: tab)
        .animation(.spring(duration: 0.4, bounce: 0.45), value: tab)
    }
}

/// 地。時間帯の色に、うろこの地紋をうっすら
struct GameGround: View {
    var part: DayPart
    var body: some View {
        ZStack {
            part.wall
            LinearGradient(colors: [.white.opacity(part == .night ? 0.04 : 0.5), .clear], startPoint: .top, endPoint: .center)
            ScalePattern(color: part == .night ? .white : Palette.ink, opacity: part == .night ? 0.05 : 0.045, cell: 26)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}
