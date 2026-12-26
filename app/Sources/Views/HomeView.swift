import SwiftUI

/// 3つの部屋をタブで行き来する：なかま（3匹の札と記録）／みまもる（カメラ）／へや（温度・エアコン・照明）。
/// タブを押すほか、横にはらっても隣の部屋へ移る（12/14 本人「スワイプで行き来」）
/// 以前は1枚の長い画面だった（2026-12-12 本人「抜本的に」→ ゲームの画面に倣って、1画面1目的に分けた）
struct HomeView: View {
    @Environment(Store.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @State private var picked: Animal?
    @State private var settings = false
    @State private var opening = HomeView.opensWithRitual
    @State private var leftAt: Date?
    @State private var tab: GameTab = HomeView.firstTab
    @State private var noSwipe: [CGRect] = []   // 横にはらう道具がある場所（カメラが2台以上のときの並び）。ここで始まったはらいは部屋を移さない
    @State private var from: Edge = .trailing   // 次の部屋が入ってくる側（右の部屋へ行くなら右から）
    @State private var tilt = Tilt()
    @State private var watch = Watch()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// 部屋を移る。並びで右の部屋なら右から、左なら左から入ってくる
    private func go(_ t: GameTab) {
        guard t != tab else { return }
        let all = GameTab.allCases
        from = all.firstIndex(of: t)! > all.firstIndex(of: tab)! ? .trailing : .leading
        withAnimation(.spring(duration: 0.38, bounce: 0.12)) { tab = t }
    }

    /// 横にはらう：左へはらうと右の部屋、右へはらうと左の部屋。縦のスクロールや小さなずれでは動かない。
    /// みまもり中（寄っている間）と、おるすばん中は移らない
    private var swipe: some Gesture {
        DragGesture(minimumDistance: 24, coordinateSpace: .global)
            .onEnded { v in
                guard !watch.on, !store.away, !noSwipe.contains(where: { $0.contains(v.startLocation) }) else { return }
                let dx = v.translation.width, dy = v.translation.height
                let fling = v.predictedEndTranslation.width
                guard abs(dx) > abs(dy) * 1.6, abs(dx) > 70 || abs(fling) > 180 else { return }
                let all = GameTab.allCases, i = all.firstIndex(of: tab)!
                let j = dx < 0 ? i + 1 : i - 1
                guard all.indices.contains(j) else { return }
                go(all[j])
            }
    }

    var body: some View {
        let part = DayPart()
        ZStack(alignment: .bottom) {
            let home = tab == .nakama && !store.away
            let stage = home && !NakamaPage.useDeck
            GameGround(part: part, counter: home ? (stage ? Stage.counter(in: UIScreen.main.bounds.size) : 252) : nil, stage: stage)
            Group {
                switch tab {
                case .nakama:
                    NakamaPage(open: { picked = $0 }, settings: { settings = true },
                               room: { go(.heya) })
                case .nozoku:
                    page("みまもる") {
                        CameraSection()
                        Footnote()
                    }
                case .heya:
                    page("へや") {
                        Hero(headline: true)
                        TempPanel()
                        AirconPanel()
                        LightPanel { go(.nozoku) }
                        Footnote()
                    }
                }
            }
            .transition(.push(from: from))
            .onPreferenceChange(NoSwipeZone.self) { noSwipe = $0 }

            GameTabBar(tab: Binding(get: { tab }, set: { go($0) }))
                .opacity(watch.on ? 0 : 1)
                .allowsHitTesting(!watch.on)
                .animation(.easeInOut(duration: watch.on ? 0.6 : 0.4), value: watch.on)

            if let t = store.toast {
                Text(t)
                    .font(Fonts.button(14))
                    .foregroundStyle(Palette.ink)
                    .padding(.horizontal, 20).padding(.vertical, 13)
                    .glass(radius: 22)
                    .padding(.bottom, 110).padding(.horizontal, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .ignoresSafeArea(.container, edges: .bottom)
        .contentShape(Rectangle())
        .simultaneousGesture(swipe)   // 画面のどこからでも（なかまの舞台は、背景の板の上が空いているので、ページだけに付けると拾えない）
        .overlay { watchLayer }
        .overlay { if opening { Opening { opening = false }.transition(.identity) } }
        .background { TouchSpy { watch.lastTouch = .now }.allowsHitTesting(false) }
        .environment(tilt)
        .environment(watch)
        .environment(\.watchCam, WatchCam(who: watch.who, t: watch.progress))   // 寄り具合を見張るのはここだけ（WatchCam の注）
        .task(id: scenePhase == .active) { await watchLoop() }
        .preferredColorScheme(part.scheme)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: store.toast)
        .animation(.spring(duration: 0.35, bounce: 0.2), value: tab)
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
        #if DEBUG
        .task {   // 画面の確認用
            let args = ProcessInfo.processInfo.arguments
            if args.contains("-sheet") || args.contains("-celebrate") {
                try? await Task.sleep(for: .milliseconds(900))
                picked = store.animals.first { $0.id == "bearded" }
            }
            if args.contains("-settings") {   // 試し撮り：設定のシートを開いた所
                try? await Task.sleep(for: .milliseconds(900))
                settings = true
            }
        }
        #endif
        .sheet(item: $picked) { a in AnimalSheet(animal: a) }
        .sheet(isPresented: $settings) { SettingsSheet() }
    }

    // MARK: みまもり

    /// 寄った先の観察動画と、暗転の幕と、起こすためのタップ受け
    @ViewBuilder private var watchLayer: some View {
        ZStack {
            if let f = watch.film {
                let a = store.animals.first(where: { $0.id == watch.who.rawValue }) ?? fallback(watch.who)
                WatchFilm(name: f, animal: a, sleeping: sleeping(a))
                    .transition(.opacity)
            }
            Color.black.opacity(watch.dark ? 1 : 0).ignoresSafeArea().allowsHitTesting(false)
            if watch.on {
                Color.clear.contentShape(Rectangle()).ignoresSafeArea()
                    .onTapGesture {
                        Haptics.brr()
                        Task { await watch.wake() }
                    }
                    .accessibilityLabel("みまもりを やめる")
                    .accessibilityAddTraits(.isButton)
            }
        }
    }

    private func fallback(_ sp: Species) -> Animal {
        Animal(id: sp.rawValue, name: sp.fallbackName, species: sp.kind, recent: [])
    }

    private func sleeping(_ a: Animal) -> Bool { store.status.mood(for: a.kind) == .sleepy }

    /// 観察動画は、いつもの様子（ぬくぬく・おやすみ）のときだけ。寒い・暑いときは、舞台のその子に寄る（様子を隠さない）
    private func film(_ sp: Species) -> String? {
        let m = store.status.mood(for: sp)
        guard m == .comfy || m == .sleepy else { return nil }
        return Watch.filmName(sp, sleeping: m == .sleepy)
    }

    /// なかまの舞台で しばらく触られなかったら、寄っていく。寄っている間は 40 秒ごとに次の子へ。
    /// 充電中だけは画面を消さない（置いて眺める額縁になる。電池で使っているときは iPhone の自動ロックに任せる）
    private func watchLoop() async {
        guard scenePhase == .active, !CommandLine.arguments.contains("-nowatch") else { return }   // UI テストは寄らせない
        UIDevice.current.isBatteryMonitoringEnabled = true
        #if DEBUG
        if let w = UserDefaults.standard.string(forKey: "watch") {   // 試し撮り：-watch crested
            watch.lastTouch = .distantPast
            if let sp = Species(rawValue: w) { watch.who = sp }
            let wake = UserDefaults.standard.double(forKey: "watchwake")   // 試し撮り：-watchwake 5（5秒後にタップしたことにする）
            if wake > 0 { Task { try? await Task.sleep(for: .seconds(wake)); await watch.wake() } }
        }
        #endif
        var since = Date.now
        defer { UIApplication.shared.isIdleTimerDisabled = false }
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1))
            let ok = tab == .nakama && !store.away && !NakamaPage.useDeck && picked == nil && !settings && !opening
            let charging = [.charging, .full].contains(UIDevice.current.batteryState)
            UIApplication.shared.isIdleTimerDisabled = watch.on && charging
            if !ok {
                if watch.on { await watch.wake() }
                continue
            }
            let night = DayPart() == .night
            if !watch.on {
                guard Date.now.timeIntervalSince(watch.lastTouch) > Watch.idle else { continue }
                #if DEBUG
                let pick = UserDefaults.standard.string(forKey: "watch").flatMap(Species.init(rawValue:))
                #else
                let pick: Species? = nil
                #endif
                let sp = pick ?? Species.allCases.filter { $0 != watch.who || watch.cycle == 0 }.randomElement() ?? .bearded
                watch.cycle += 1
                since = .now
                await watch.begin(sp, film: reduceMotion ? nil : film(sp), night: night)
            } else if Date.now.timeIntervalSince(since) > Watch.stay {
                let sp = Species.allCases.filter { $0 != watch.who }.randomElement() ?? .bearded
                since = .now
                await watch.next(sp, film: reduceMotion ? nil : film(sp), night: night)
            }
        }
    }

    private func page<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                GameText(title, size: 28)
                    .padding(.top, 6)
                content()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 130)
        }
        .scrollIndicators(.hidden)
        .defaultScrollAnchor(HomeView.startsAtBottom ? .bottom : .top)
        .refreshable { await store.refresh() }
    }

    private static var startsAtBottom: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("-bottom")
        #else
        return false
        #endif
    }

    private static var firstTab: GameTab {
        #if DEBUG
        let a = ProcessInfo.processInfo.arguments
        if a.contains("-temp") || a.contains("-bottom") || a.contains("-lighton") { return .heya }
        if a.contains("-camzoom") || a.contains("-cam") { return .nozoku }
        #endif
        return .nakama
    }

    private static var opensWithRitual: Bool {
        #if DEBUG
        return !ProcessInfo.processInfo.arguments.contains("-noopen")
        #else
        return true
        #endif
    }
}

/// 見出しと大きな数字。数字が主役
private struct Hero: View {
    @Environment(Store.self) private var store
    var headline = true

    var body: some View {
        let st = store.status
        VStack(alignment: .leading, spacing: 6) {
            if headline {
                HStack(spacing: 8) {
                    Circle().fill(dot(st)).frame(width: 10, height: 10)
                    Text(st.headline).font(Fonts.mincho(20)).foregroundStyle(Palette.ink)
                }
            }
            HStack(alignment: .lastTextBaseline, spacing: 2) {
                GameText(tempText, size: 64, fill: .white, width: 5, drop: 5, font: Fonts.number(64))
                    .contentTransition(.numericText())
                GameText("℃", size: 24, fill: .white, width: 3, drop: 3, font: Fonts.number(24))
                    .padding(.bottom, 8)
            }
            .opacity(st.dimmed ? 0.35 : 1)
            .animation(.snappy, value: tempText)
            .accessibilityElement(children: .combine)
            HStack(spacing: 14) {
                if let h = store.env?.latest?.humid {
                    fact("drop.fill", "湿度 \(Int(h.rounded()))%")
                }
                if let age = ageText { fact("clock.fill", age) }
                fact("house.fill", store.env?.source.map { "部屋 · \($0)" } ?? "部屋の空気")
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

    /// 温度計の名前（母艦が送る。2026-12-26 にスタックチャンから SwitchBot へ替えた）
    private var sensor: String { store.env?.source ?? "温度計" }

    private func explain(_ st: Status) -> String {
        let lo = Int(store.env?.comfortLow ?? 20), hi = Int(store.env?.comfortHigh ?? 26)
        switch st {
        case .ok: return "\(lo)〜\(hi)℃ の間。ちょうどいい"
        case .cold: return "\(lo)℃ を下回っています。下の エアコン から暖房を送れます"
        case .hot: return "\(hi)℃ を超えています。こちらがつけた暖房なら、母艦が止めます"
        case .stale(let m): return "最後に届いたのは \(m)分前。\(sensor) の電源と Wi-Fi を見てね"
        case .noData: return "\(sensor) から、まだ届いていません"
        case .unreachable: return "Tailscale が つながっているか見てね。数字は最後に見えた値です"
        case .noServer: return "右上の設定から、Mac の住所を入れてください"
        case .loading: return " "
        }
    }
}

/// 右上の「おるすばん／ただいま」。出かけるときに押すと、家の様子が先に出る
struct AwayToggle: View {
    @Environment(Store.self) private var store

    var body: some View {
        Button {
            Sfx.play(store.away ? .home : .away)
            withAnimation(.spring(duration: 0.5, bounce: 0.2)) { store.away.toggle() }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: store.away ? "house.fill" : "figure.walk")
                    .font(.system(size: 14, weight: .heavy))
                    .contentTransition(.symbolEffect(.replace))
                Text(store.away ? "ただいま" : "おるすばん").font(Fonts.button(13))
                    .contentTransition(.interpolate)
            }
            .foregroundStyle(store.away ? Palette.cream : Palette.ink)
            .padding(.horizontal, 14)
            .frame(height: 44)
        }
        .buttonStyle(ChunkyStyle(fill: store.away ? Palette.walnut : Palette.paper, radius: 22, thick: 2, sound: false))
        .sensoryFeedback(.selection, trigger: store.away)
        .accessibilityLabel(store.away ? "ただいま。ふだんの画面に戻す" : "おるすばん。家の様子を先に出す")
    }
}

/// おるすばん中のいちばん上：3匹がそろって留守番している絵と、家は だいじょうぶ？の答え
struct AwayScene: View {
    @Environment(Store.self) private var store
    @AppStorage(Scenery.key) private var stored = Scenery.ny.rawValue
    @AppStorage(Scenery.dailyKey) private var daily = false

    var body: some View {
        let st = store.status
        VStack(alignment: .leading, spacing: 14) {
            ZStack(alignment: .topLeading) {
                if Stage.hasPlate {
                    // ホームと同じ店を、窓の高さからカウンターまで切り取る。3匹はいつもの居場所で、いまの気分の動き
                    GeometryReader { g in window(g.size.width) }
                } else {
                    // 店じまい後のカウンター：紙の地に、下に木の台。光のにじみは使わない
                    RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Palette.cream)
                    VStack(spacing: 0) {
                        Spacer()
                        Palette.woodDark.frame(height: 4)
                        Palette.wood.frame(height: 54)
                    }
                    art.padding(.top, 52).padding(.horizontal, 12)
                }
                Bubble(text: say(st), size: 12).padding(.top, 14).padding(.leading, 16)
            }
            .frame(height: 280)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(Palette.outline, lineWidth: 3))
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Palette.outline).offset(y: 6))

            HStack(spacing: 10) {
                Circle().fill(st == .ok ? Palette.go : Palette.chill).frame(width: 10, height: 10)
                Text(verdict(st)).font(Fonts.mincho(24)).foregroundStyle(Palette.ink)
            }
            chip("wind", "エアコン \(store.env?.aircon ?? "—")")
            HStack(spacing: 8) {
                chip(store.env?.light?.on == true ? "lightbulb.fill" : "lightbulb", store.env?.light?.on == true ? "照明 ついてる" : "照明 消えてる")
                if let seen = store.lastSeen { chip("eye", "\(seen.formatted(.dateTime.hour().minute())) に見た") }
            }
        }
    }

    /// 板の y 0.20〜0.625 を、カードの幅いっぱいに写す
    private func window(_ width: CGFloat) -> some View {
        let plateH = width / Stage.aspect
        let top = plateH * 0.20
        return ZStack(alignment: .topLeading) {
            if let ui = Stage.image(DayPart(), Scenery.current(stored, daily: daily)) {
                Image(uiImage: ui).resizable().frame(width: width, height: plateH).offset(y: -top)
            }
            ForEach(Species.allCases.sorted { Stage.spot($0).foot < Stage.spot($1).foot }) { sp in
                let s = Stage.spot(sp)
                let h = plateH * s.height
                ActorFigure(species: sp, loop: Act.loop(for: store.status.mood(for: sp)), height: h)
                    .position(x: width * s.x, y: plateH * s.foot - top - h / 2)
            }
        }
        .frame(width: width, alignment: .topLeading)
        .clipped()
        // 板は上へずらして切り取っている。切り取りは見た目だけなので、上の「ただいま」へのタップを奪わないように
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder private var art: some View {
        if Bundle.main.url(forResource: "orusuban", withExtension: "mp4") != nil {
            LoopVideo(name: "orusuban").aspectRatio(16 / 9, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        } else if let img = DrawnArt.named("scene-orusuban") {
            img.resizable().interpolation(.high).scaledToFit()
        } else {
            HStack(spacing: -8) {
                ForEach([Species.bearded, .leopard, .crested], id: \.self) { sp in
                    Critter(species: sp, mood: store.status.mood(for: sp), size: 100)
                }
            }
        }
    }

    private func verdict(_ st: Status) -> String {
        switch st {
        case .ok, .loading: "家は だいじょうぶ"
        default: st.headline
        }
    }

    private func say(_ st: Status) -> String {
        switch st {
        case .ok, .loading: "おるすばん してるよ"
        case .cold: "ちょっと さむい…"
        case .hot: "あつい〜"
        default: "…ようすが わからない"
        }
    }

    private func chip(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 10, weight: .bold))
            Text(text).font(Fonts.maru(12)).lineLimit(1)
        }
        .foregroundStyle(Palette.ink)
        .padding(.horizontal, 10).padding(.vertical, 7)
        .background(Palette.paper.opacity(0.75), in: Capsule())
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

/// 部屋を移す横はらいを、ここでは受けない（中に横へめくる道具がある）。global の枠で渡す
struct NoSwipeZone: PreferenceKey {
    static let defaultValue: [CGRect] = []
    static func reduce(value: inout [CGRect], nextValue: () -> [CGRect]) { value += nextValue() }
}

extension View {
    func noSwipeZone(_ on: Bool = true) -> some View {
        background { GeometryReader { g in Color.clear.preference(key: NoSwipeZone.self, value: on ? [g.frame(in: .global)] : []) } }
    }
}
