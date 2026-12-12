import SwiftUI

/// なかま（ホーム）。3匹の札を横に送って、まんなかの子に その場で記録する。
/// 上に温度・湿度の数、下に4つの記録ボタン。札をタップすると、その子の記録帳が開く
struct NakamaPage: View {
    @Environment(Store.self) private var store
    var open: (Animal) -> Void
    var settings: () -> Void

    @State private var tilt = Tilt()
    @State private var focus: String? = Species.bearded.rawValue
    @State private var reaction: [String: Reaction] = [:]
    @State private var said: [String: String] = [:]
    @State private var hop: [String: Int] = [:]
    @State private var undo: (id: String, line: String)?
    @State private var celebrate: (species: Species, name: String, n: Int)?
    @State private var busy = false
    @State private var tick = 0
    @State private var soft = 0
    @State private var seed = Calendar.current.component(.hour, from: .now)

    private let cardW: CGFloat = 262

    var body: some View {
        VStack(spacing: 10) {
            top
            meters
            if store.away {
                AwayScene().padding(.horizontal, 20)
                    .transition(.scale(0.9).combined(with: .opacity))
                Spacer(minLength: 0)
            } else {
                deck
                belowCard
                Spacer(minLength: 0)
                dock
            }
        }
        .padding(.bottom, 118)   // 下のタブの分
        .overlay(alignment: .bottom) {
            if let u = undo { undoBar(u.id, u.line).padding(.bottom, 200).transition(.scale(0.8).combined(with: .opacity)) }
        }
        .overlay {
            if let c = celebrate {
                Celebration(species: c.species, name: c.name, streak: c.n) { celebrate = nil }
            }
        }
        .animation(.spring(duration: 0.4, bounce: 0.35), value: undo?.line)
        .sensoryFeedback(.impact(weight: .medium), trigger: tick)
        .sensoryFeedback(.impact(weight: .light), trigger: soft)
        .onAppear { tilt.start() }
        .onDisappear { tilt.stop() }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(14))
                seed += 1
            }
        }
    }

    // MARK: 上

    private var top: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                AppMark(size: 15)
                if let seen = store.lastSeen {
                    Text("\(seen.formatted(.dateTime.hour().minute())) に のぞいた")
                        .font(Fonts.label(10)).foregroundStyle(Palette.inkSoft)
                        .padding(.leading, 4)
                }
            }
            Spacer()
            AwayToggle()
            Button(action: settings) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Palette.ink)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(ChunkyStyle(fill: Palette.paper, radius: 22, thick: 4, outline: Palette.line))
            .accessibilityLabel("設定")
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
    }

    private var meters: some View {
        HStack(spacing: 8) {
            CounterPill(system: "thermometer.medium", color: statusColor, value: tempText, unit: "℃")
            if let h = store.env?.latest?.humid {
                CounterPill(system: "drop.fill", color: Palette.mark, value: "\(Int(h.rounded()))", unit: "%")
            }
            Spacer(minLength: 0)
            Text(store.status.headline)
                .font(Fonts.label(12))
                .foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.7)
                .padding(.horizontal, 12).frame(height: 30)
                .background(statusColor, in: Capsule())
                .overlay(Capsule().strokeBorder(Palette.outline, lineWidth: 2))
                .padding(.bottom, 4)
        }
        .padding(.horizontal, 20)
    }

    // MARK: 札

    private var deck: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 4) {
                ForEach(members) { a in
                    Button { open(a) } label: {
                        CritterCard(animal: a, mood: store.status.mood(for: a.kind), reaction: reaction[a.id],
                                    tilt: focus == a.id ? tilt.angle : .zero, width: cardW, hop: hop[a.id] ?? 0)
                            .environment(\.colorScheme, .light)
                    }
                    .buttonStyle(SquishStyle())
                    .scrollTransition(.interactive, axis: .horizontal) { v, phase in
                        v.scaleEffect(phase.isIdentity ? 1 : 0.84)
                            .rotation3DEffect(.degrees(phase.value * -18), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
                            .opacity(phase.isIdentity ? 1 : 0.75)
                    }
                    .id(a.id)
                }
            }
            .scrollTargetLayout()
            .padding(.top, 22).padding(.bottom, 8)
        }
        .scrollIndicators(.hidden)
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $focus)
        .contentMargins(.horizontal, (UIScreen.main.bounds.width - cardW) / 2, for: .scrollContent)
        .scrollClipDisabled()
        .overlay(alignment: .top) { bubble.offset(y: -6) }
        .sensoryFeedback(.selection, trigger: focus)
    }

    private var bubble: some View {
        let a = current
        let line = said[a.id] ?? Speech.line(a.kind, mood: store.status.mood(for: a.kind), status: store.status,
                                             fedToday: a.lastFeed?.dayLabel == "きょう", streak: a.streak ?? 0, seed: seed)
        return Bubble(text: line, size: 13)
            .id(a.id + line)
            .transition(.scale(0.6, anchor: .bottom).combined(with: .opacity))
            .animation(.spring(duration: 0.4, bounce: 0.45), value: line)
    }

    private var belowCard: some View {
        let a = current
        let n = a.streak ?? 0
        return HStack(spacing: 10) {
            RarityStars(count: RarityStars.tier(n), size: 16)
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                ForEach(members) { m in
                    Circle().fill(m.id == a.id ? m.kind.accent : Palette.line)
                        .frame(width: m.id == a.id ? 22 : 8, height: 8)
                        .animation(.spring(duration: 0.3), value: focus)
                }
            }
        }
        .padding(.horizontal, 34)
        .padding(.top, -4)
    }

    // MARK: 記録

    private var dock: some View {
        let a = current
        return HStack(spacing: 10) {
            CareButton(title: "ごはん", system: "leaf.fill", color: Palette.go) { await record(a, "feed", false, .eat) }
            CareButton(title: "うんち", system: "sparkles", color: Palette.lamp) { await record(a, "poop", false, .relief) }
            CareButton(title: "ゆるい", system: "drop.fill", color: Palette.chill) { await record(a, "poop", true, .unwell) }
            CareButton(title: "たべない", system: "hand.raised.fill", color: Color(hex: 0xA77BFF)) { await record(a, "refuse", false, .unwell) }
        }
        .disabled(busy)
        .padding(.horizontal, 16)
    }

    private func record(_ a: Animal, _ kind: String, _ loose: Bool, _ r: Reaction) async {
        busy = true
        defer { busy = false }
        if loose || kind == "refuse" { soft += 1 } else { tick += 1 }
        reaction[a.id] = r
        hop[a.id, default: 0] += 1
        said[a.id] = Speech.reacted(a.kind, r, refused: kind == "refuse")
        guard let reply = await store.log(a, kind: kind, loose: loose), reply.ok else {
            reaction[a.id] = nil
            said[a.id] = nil
            store.show("Mac に とどきませんでした。もう一度どうぞ")
            return
        }
        if let l = reply.line { undo = (a.id, l) }
        if reply.celebrate == true {
            try? await Task.sleep(for: .milliseconds(650))
            celebrate = (a.kind, a.name, reply.animal?.streak ?? a.streak ?? 0)
        }
        let line = reply.line
        Task {
            try? await Task.sleep(for: .seconds(4))
            if undo?.line == line { reaction[a.id] = nil }
            try? await Task.sleep(for: .seconds(4))
            if undo?.line == line { undo = nil; said[a.id] = nil }
        }
    }

    private func undoBar(_ id: String, _ line: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill").font(.system(size: 20, weight: .bold)).foregroundStyle(Palette.go)
            Text("きろくした！").font(Fonts.button(15)).foregroundStyle(Palette.ink)
            Button("とりけす") {
                undo = nil
                reaction[id] = nil
                said[id] = nil
                if let a = store.animals.first(where: { $0.id == id }) { Task { await store.undo(a, line: line) } }
            }
            .font(Fonts.button(13))
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 12).frame(height: 32)
            .buttonStyle(ChunkyStyle(fill: Palette.sky, radius: 16, thick: 3, outline: Palette.line))
        }
        .padding(.leading, 14).padding(.trailing, 8).padding(.vertical, 6)
        .glass(radius: 24)
    }

    // MARK: 値

    private var members: [Animal] {
        [Species.bearded, .leopard, .crested].map { sp in
            store.animals.first { $0.id == sp.rawValue } ?? Animal(id: sp.rawValue, name: sp.fallbackName, species: sp.kind, recent: [])
        }
    }

    private var current: Animal { members.first { $0.id == focus } ?? members[0] }

    private var tempText: String {
        guard let t = store.env?.latest?.temp else { return "--.-" }
        return String(format: "%.1f", t)
    }

    private var statusColor: Color {
        switch store.status {
        case .ok: Palette.go
        case .cold: Palette.chill
        case .hot: Palette.stop
        default: Palette.inkSoft
        }
    }
}

/// 記録の大きなボタン。色の板＋白いアイコン＋縁取りの字。押すと沈む
struct CareButton: View {
    var title: String
    var system: String
    var color: Color
    var action: () async -> Void
    @State private var running = false

    var body: some View {
        Button {
            Task { running = true; await action(); running = false }
        } label: {
            VStack(spacing: 2) {
                ZStack {
                    if running { ProgressView().tint(.white) } else {
                        Image(systemName: system).font(.system(size: 24, weight: .heavy)).foregroundStyle(.white)
                            .shadow(color: Palette.ink.opacity(0.4), radius: 0, x: 0, y: 2)
                    }
                }
                .frame(height: 30)
                GameText(title, size: 14, width: 2, drop: 1.5)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 74)
        }
        .buttonStyle(ChunkyStyle(fill: color, radius: 20, thick: 6, outline: Palette.outline))
        .accessibilityLabel(title)
    }
}
