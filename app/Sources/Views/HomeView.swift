import SwiftUI

/// 1画面。上から「大丈夫？」→「見たい」→「きのうから どう？」→「寒いなら つける」の順
struct HomeView: View {
    @Environment(Store.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @State private var picked: Animal?
    @State private var settings = false
    @State private var opening = HomeView.opensWithRitual
    @State private var leftAt: Date?

    var body: some View {
        let part = DayPart()
        ZStack(alignment: .bottom) {
            WashiWall(part: part)
            ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    TopBar(part: part) { settings = true }
                    Hero()
                    EssenceRow { picked = $0 }
                    CameraSection().id("camera")
                    TempPanel().id("temp")
                    AirconPanel()
                    LightPanel { withAnimation(.smooth(duration: 0.6)) { reader.scrollTo("camera", anchor: .top) } }
                    Footnote().id("bottom")
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
            .refreshable { await store.refresh() }
            #if DEBUG
            .task {   // 画面の確認用（-bottom で下まで送る）
                let args = ProcessInfo.processInfo.arguments
                if args.contains("-bottom") || args.contains("-temp") {
                    try? await Task.sleep(for: .milliseconds(400))
                    if args.contains("-temp") { reader.scrollTo("temp", anchor: .top) } else { reader.scrollTo("bottom", anchor: .bottom) }
                }
            }
            #endif
            }

            if let t = store.toast {
                Text(t)
                    .font(Fonts.maru(14))
                    .foregroundStyle(Palette.ink)
                    .padding(.horizontal, 20).padding(.vertical, 13)
                    .glass(radius: 22)
                    .padding(.bottom, 18).padding(.horizontal, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .overlay { if opening { Opening { opening = false }.transition(.identity) } }
        .preferredColorScheme(part.scheme)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: store.toast)
        .onChange(of: scenePhase) { _, phase in   // 3時間以上あけて戻ったときだけ、もう一度判子を押す
            if phase == .background { leftAt = .now }
            if phase == .active, let t = leftAt, Date.now.timeIntervalSince(t) > 3 * 3600 { opening = true }
        }
        .task(id: scenePhase == .active) {
            guard scenePhase == .active else { return }
            while !Task.isCancelled {
                await store.refresh()
                try? await Task.sleep(for: .seconds(60))
            }
        }
        .sheet(item: $picked) { AnimalSheet(animal: $0) }
        .sheet(isPresented: $settings) { SettingsSheet() }
    }

    private static var opensWithRitual: Bool {
        #if DEBUG
        return !ProcessInfo.processInfo.arguments.contains("-noopen")
        #else
        return true
        #endif
    }
}

private struct TopBar: View {
    @Environment(Store.self) private var store
    var part: DayPart
    var openSettings: () -> Void

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 5) {
                Text("REPTILES CAFE").font(Fonts.label(11, .heavy)).tracking(4).foregroundStyle(Palette.inkSoft)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(part.greeting).font(Fonts.mincho(21)).foregroundStyle(Palette.ink)
                    if let seen = store.lastSeen {
                        Text("\(seen.formatted(.dateTime.hour().minute())) に のぞいた")
                            .font(Fonts.maru(11)).foregroundStyle(Palette.inkSoft)
                    }
                }
            }
            Spacer()
            Button(action: openSettings) {
                Image(systemName: "gearshape")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(Palette.ink)
                    .frame(width: 44, height: 44)
                    .glassCircle()
            }
            .buttonStyle(SquishStyle())
            .accessibilityLabel("設定")
        }
        .foregroundStyle(Palette.ink)
        .padding(.top, 6)
    }

}

/// 見出しと大きな数字。数字が主役
private struct Hero: View {
    @Environment(Store.self) private var store

    var body: some View {
        let st = store.status
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Circle().fill(dot(st)).frame(width: 10, height: 10)
                Text(st.headline).font(Fonts.mincho(20)).foregroundStyle(Palette.ink)
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(tempText).font(Fonts.display(108)).foregroundStyle(Palette.ink).tracking(-3)
                    .contentTransition(.numericText())
                Text("℃").font(Fonts.display(30)).foregroundStyle(Palette.inkSoft)
            }
            .opacity(st.dimmed ? 0.35 : 1)
            .animation(.snappy, value: tempText)
            .accessibilityElement(children: .combine)
            HStack(spacing: 14) {
                if let h = store.env?.latest?.humid {
                    fact("drop.fill", "湿度 \(Int(h.rounded()))%")
                }
                if let age = ageText { fact("clock.fill", age) }
                fact("house.fill", "部屋の空気")
            }
            .opacity(st.dimmed ? 0.5 : 1)
            Text(explain(st)).font(Fonts.maru(13)).foregroundStyle(Palette.inkSoft)
                .padding(.top, 4)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var tempText: String {
        guard let t = store.env?.latest?.temp else { return "--.-" }
        return String(format: "%.1f", t)
    }

    private var ageText: String? {
        if store.failing, let seen = store.lastSeen {
            return "\(seen.formatted(.dateTime.hour().minute())) の控え"
        }
        guard let m = store.env?.latest?.ageMin else { return nil }
        return m <= 1 ? "いま" : "\(m)分前"
    }

    private func fact(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 11, weight: .bold))
            Text(text).font(Fonts.maru(13))
        }
        .foregroundStyle(Palette.inkSoft)
    }

    private func dot(_ st: Status) -> Color {
        switch st {
        case .ok: Palette.go
        case .cold: Palette.chill
        case .hot: Palette.stop
        case .loading: Palette.inkSoft.opacity(0.4)
        default: Palette.inkSoft
        }
    }

    private func explain(_ st: Status) -> String {
        let lo = Int(store.env?.comfortLow ?? 20), hi = Int(store.env?.comfortHigh ?? 26)
        switch st {
        case .ok: return "\(lo)〜\(hi)℃ の間。ちょうどいい"
        case .cold: return "\(lo)℃ を下回っています。下の エアコン から暖房を送れます"
        case .hot: return "\(hi)℃ を超えています。こちらがつけた暖房なら、母艦が止めます"
        case .stale(let m): return "最後に届いたのは \(m)分前。スタックチャンの電源を見てね"
        case .noData: return "スタックチャンの温度計から、まだ届いていません"
        case .unreachable: return "Tailscale が つながっているか見てね。数字は最後に見えた値です"
        case .noServer: return "右上の設定から、Mac の住所を入れてください"
        case .loading: return " "
        }
    }
}

/// 3匹の札。それぞれの気配（とろ火・墨のかすれ・朧月）の前に座っている。タップで最近の記録
private struct EssenceRow: View {
    @Environment(Store.self) private var store
    var open: (Animal) -> Void
    @State private var hop: String?

    var body: some View {
        let mood = store.status.mood
        HStack(spacing: 10) {
            ForEach(members) { a in
                Button {
                    hop = a.id
                    open(a)
                } label: {
                    EssenceTile(animal: a, mood: mood, hopping: hop == a.id)
                }
                .buttonStyle(SquishStyle())
                .accessibilityLabel("\(a.name)（\(a.kind.essence)）の記録。\(feedLine(a))")
            }
        }
        .onChange(of: hop) { _, v in
            guard v != nil else { return }
            Task { try? await Task.sleep(for: .milliseconds(260)); hop = nil }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: hop)
    }

    private var members: [Animal] {
        let order: [Species] = [.bearded, .leopard, .crested]
        return order.map { sp in
            store.animals.first { $0.id == sp.rawValue }
                ?? Animal(id: sp.rawValue, name: sp.fallbackName, species: sp.kind, recent: [])
        }
    }
}

private func feedLine(_ a: Animal) -> String {
    guard let f = a.lastFeed else { return "ごはん —" }
    return "ごはん \(f.dayLabel)"
}

private struct EssenceTile: View {
    var animal: Animal
    var mood: Mood
    var hopping: Bool

    var body: some View {
        let sp = animal.kind
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                VerticalName(text: animal.name)
                Spacer(minLength: 0)
                Seal(species: sp, size: 20)
            }
            Spacer(minLength: 0)
            VStack(spacing: 1) {
                Text(sp.essence).font(Fonts.mincho(10)).foregroundStyle(Palette.inkSoft)
                Text(feedLine(animal)).font(Fonts.maru(11)).foregroundStyle(Palette.ink.opacity(0.8))
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 11)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .frame(height: 200)
        .background {   // 気配と本体は背景に置く（札の幅を押し広げない）
            ZStack {
                TileFill(species: sp)
                Aura(species: sp, size: 132).offset(y: 6)
                Critter(species: sp, mood: mood, size: 82)
                    .offset(y: hopping ? 6 : 16)
                    .animation(.spring(response: 0.28, dampingFraction: 0.45), value: hopping)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Palette.ink.opacity(0.06), lineWidth: 1))
    }
}

/// 札の地。昼はそれぞれの色をうすく敷いた和紙、夜は墨の夜にうっすら
private struct TileFill: View {
    var species: Species
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        if scheme == .dark {
            Color.white.opacity(0.045)
        } else {
            species.tint.opacity(0.75)
        }
    }
}

/// 縦書きの名前（明朝）
private struct VerticalName: View {
    var text: String
    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(text.enumerated()), id: \.offset) { _, ch in
                Text(String(ch)).font(Fonts.mincho(17)).foregroundStyle(Palette.ink)
            }
        }
        .accessibilityHidden(true)
    }
}

private struct Footnote: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("映すのは 見ている間だけ。保存しません。音も取りません", systemImage: "eye")
            Label("家の Mac から、Tailscale の中だけで届けています", systemImage: "lock.fill")
        }
        .font(Fonts.maru(11))
        .foregroundStyle(Palette.inkSoft)
        .labelStyle(SmallIconLabel())
        .padding(.top, 4)
    }
}

struct SmallIconLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            configuration.icon.font(.system(size: 10, weight: .bold)).frame(width: 14)
            configuration.title
        }
    }
}

#Preview {
    HomeView().environment(Store())
}
