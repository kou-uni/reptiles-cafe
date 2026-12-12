import SwiftUI

/// 1画面。上から「大丈夫？」→「見たい」→「きのうから どう？」→「寒いなら つける」の順
struct HomeView: View {
    @Environment(Store.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @State private var picked: Animal?
    @State private var settings = false

    var body: some View {
        let part = DayPart()
        ZStack(alignment: .bottom) {
            part.wall.ignoresSafeArea()
            WallDecor()
            ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    TopBar(part: part) { settings = true }
                    Hero()
                    Shelf { picked = $0 }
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
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: store.toast)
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
}

/// 壁の隅の葉（平らな色。少しだけ濃い同系色）
private struct WallDecor: View {
    var body: some View {
        GeometryReader { g in
            LeafSpray(color: Palette.ink.opacity(0.045), size: 230)
                .rotationEffect(.degrees(200))
                .position(x: g.size.width - 30, y: 40)
            LeafSpray(color: Palette.ink.opacity(0.035), size: 260)
                .rotationEffect(.degrees(20))
                .position(x: 10, y: g.size.height - 60)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

private struct TopBar: View {
    @Environment(Store.self) private var store
    var part: DayPart
    var openSettings: () -> Void

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("Reptiles").font(Fonts.label(19, .heavy))
                    Text("Cafe").font(Fonts.label(19, .heavy)).foregroundStyle(Palette.woodDark)
                }
                Text(subtitle).font(Fonts.maru(12)).foregroundStyle(Palette.inkSoft)
            }
            Spacer()
            Button(action: openSettings) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 17, weight: .semibold))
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

    private var subtitle: String {
        guard let seen = store.lastSeen else { return part.greeting }
        return "\(part.greeting) · \(seen.formatted(.dateTime.hour().minute())) に のぞいた"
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
                Text(st.headline).font(Fonts.maru(22)).foregroundStyle(Palette.ink)
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(tempText).font(Fonts.number(104)).foregroundStyle(Palette.ink)
                    .contentTransition(.numericText())
                Text("℃").font(Fonts.label(30, .heavy)).foregroundStyle(Palette.inkSoft)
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

/// 枝の上の3匹。タップで最近の記録
private struct Shelf: View {
    @Environment(Store.self) private var store
    var open: (Animal) -> Void
    @State private var hop: String?

    var body: some View {
        let mood = store.status.mood
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 0) {
                ForEach(members) { a in
                    Button {
                        hop = a.id
                        open(a)
                    } label: {
                        Critter(species: a.kind, mood: mood, size: 92)
                            .offset(y: hop == a.id ? -10 : 0)
                            .animation(.spring(response: 0.28, dampingFraction: 0.45), value: hop)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SquishStyle())
                    .accessibilityLabel("\(a.name)の記録")
                }
            }
            .padding(.bottom, -14)
            GeometryReader { g in Branch(width: g.size.width) }.frame(height: 20)
            HStack(alignment: .top, spacing: 0) {
                ForEach(members) { a in
                    VStack(spacing: 2) {
                        Text(a.name).font(Fonts.maru(15)).foregroundStyle(Palette.ink)
                        Text(feedLine(a)).font(Fonts.maru(11)).foregroundStyle(Palette.inkSoft)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.top, 8)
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

    private func feedLine(_ a: Animal) -> String {
        guard let f = a.lastFeed else { return "ごはん —" }
        return "ごはん \(f.dayLabel)"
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
