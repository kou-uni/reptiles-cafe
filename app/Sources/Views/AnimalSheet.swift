import SwiftUI

/// 1匹のページ。主役はその子。押したら顔で返ってくるワンタップ記録と、最近の記録。
/// 記録は家の Mac の log/<id>.csv に1行（日付だけ。時刻は書かない）。少し待ってから GitHub へ
struct AnimalSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.colorScheme) private var scheme
    var animal: Animal
    @State private var reaction: Reaction?
    @State private var said: String?
    @State private var pets = 0
    @State private var hop = 0
    @State private var undoLine: String?
    @State private var busy = false
    @State private var celebrate: Int?
    @State private var tick = 0          // 触覚の合図（記録）
    @State private var soft = 0          // 触覚の合図（ゆるい・食べなかった）

    /// 記録で置き換わった新しい様子を見る
    private var me: Animal { store.animals.first { $0.id == animal.id } ?? animal }

    var body: some View {
        let sp = animal.kind
        let mood = store.status.mood(for: sp)
        ScrollView {
            VStack(spacing: 16) {
                stage(sp, mood)
                nameplate(sp)
                buttons(sp)
                if let line = undoLine { undoBar(line) }
                streakLine(sp)
                history
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
        }
        .scrollIndicators(.hidden)
        .overlay {
            if let n = celebrate {
                Celebration(species: sp, name: me.name, streak: n) { celebrate = nil }
            }
        }
        .animation(.spring(duration: 0.4, bounce: 0.25), value: undoLine)
        .sensoryFeedback(.impact(weight: .light), trigger: tick)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: soft)
        .sensoryFeedback(.selection, trigger: pets)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground { SheetFill(species: sp) }
        .presentationCornerRadius(34)
        #if DEBUG
        .task {
            if ProcessInfo.processInfo.arguments.contains("-celebrate") {
                try? await Task.sleep(for: .milliseconds(700))
                celebrate = 5
            }
        }
        #endif
    }

    // MARK: 舞台：その子が大きく。さわると返事をする

    private func stage(_ sp: Species, _ mood: Mood) -> some View {
        let line = said ?? Speech.line(sp, mood: mood, status: store.status, fedToday: me.lastFeed?.dayLabel == "きょう",
                                       streak: me.streak ?? 0, seed: Calendar.current.component(.hour, from: .now))
        return ZStack {
            // すみかの窓。その子は窓の下端に立ち、頭が窓の上へはみ出す
            let win = RoundedRectangle(cornerRadius: 20, style: .continuous)
            HabitatScene(species: sp, tilt: .zero)
                .frame(width: 300, height: 170)
                .clipShape(win)
                .overlay(win.strokeBorder(sp.cardColors[0], lineWidth: 4).padding(3))
                .overlay(win.strokeBorder(Palette.outline, lineWidth: 3))
                .background(win.fill(Palette.outline).offset(y: 6))
                .offset(y: 40)
            Critter(species: sp, mood: mood, size: 210, reaction: reaction)
                .compositingGroup()
                .shadow(color: Palette.outline, radius: 0, x: 1.6, y: 0)
                .shadow(color: Palette.outline, radius: 0, x: -1.6, y: 0)
                .shadow(color: Palette.outline, radius: 0, x: 0, y: 1.6)
                .shadow(color: Palette.outline, radius: 0, x: 0, y: -1.6)
                .id(reaction?.rawValue ?? "mood")
                .transition(.scale(scale: 0.86).combined(with: .opacity))
                .keyframeAnimator(initialValue: Hop(), trigger: hop) { v, k in
                    v.scaleEffect(x: k.squashX, y: k.squashY, anchor: .bottom).offset(y: k.y)
                } keyframes: { _ in
                    KeyframeTrack(\.y) {
                        CubicKeyframe(0, duration: 0.06)
                        SpringKeyframe(-26, duration: 0.18, spring: .snappy)
                        SpringKeyframe(0, duration: 0.32, spring: .bouncy)
                    }
                    KeyframeTrack(\.squashY) {
                        CubicKeyframe(0.9, duration: 0.06)
                        CubicKeyframe(1.08, duration: 0.18)
                        SpringKeyframe(1, duration: 0.32, spring: .bouncy)
                    }
                    KeyframeTrack(\.squashX) {
                        CubicKeyframe(1.08, duration: 0.06)
                        CubicKeyframe(0.95, duration: 0.18)
                        SpringKeyframe(1, duration: 0.32, spring: .bouncy)
                    }
                }
                .onTapGesture {
                    pets += 1
                    hop += 1
                    withAnimation(.snappy) { said = Speech.petted(sp, pets) }
                }
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel("\(me.name)をなでる")
        }
        .frame(height: 250)
        .overlay(alignment: .top) {
            Bubble(text: line, size: 14).offset(y: -4)
        }
        .padding(.top, 34)
        .animation(.spring(duration: 0.45, bounce: 0.3), value: reaction)
        .animation(.snappy, value: line)
    }

    private func nameplate(_ sp: Species) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 10) {
                GameText(me.name, size: 34)
                ElementBadge(species: sp, size: 34)
            }
            Text("No.\(String(format: "%03d", sp.number)) ・ \(sp.essence) ・ \(me.species)").font(Fonts.label(12)).foregroundStyle(Palette.inkSoft)
            RarityStars(count: RarityStars.tier(me.streak ?? 0), size: 18).padding(.top, 4)
        }
    }

    // MARK: ワンタップ記録

    private func buttons(_ sp: Species) -> some View {
        HStack(spacing: 10) {
            CareButton(title: "ごはん", system: "leaf.fill", color: Palette.go) { await record(sp, "feed", false, .eat) }
            CareButton(title: "うんち", system: "sparkles", color: Palette.lamp) { await record(sp, "poop", false, .relief) }
            CareButton(title: "ゆるい", system: "drop.fill", color: Palette.chill) { await record(sp, "poop", true, .unwell) }
            CareButton(title: "たべない", system: "hand.raised.fill", color: Color(hex: 0xA77BFF)) { await record(sp, "refuse", false, .unwell) }
        }
        .disabled(busy || (store.baseURL == nil && !store.demo))
    }

    private func record(_ sp: Species, _ kind: String, _ loose: Bool, _ r: Reaction) async {
        busy = true
        defer { busy = false }
        if loose || kind == "refuse" { soft += 1 } else { tick += 1 }
        reaction = r
        hop += 1
        said = Speech.reacted(sp, r, refused: kind == "refuse")
        guard let reply = await store.log(me, kind: kind, loose: loose), reply.ok else {
            reaction = nil
            said = nil
            store.show("Mac に とどきませんでした。もう一度どうぞ")
            return
        }
        undoLine = reply.line
        if reply.celebrate == true {
            try? await Task.sleep(for: .milliseconds(650))
            celebrate = reply.animal?.streak ?? me.streak ?? 0
        }
        Task {   // しばらくしたら いつもの顔に戻る
            let line = reply.line
            try? await Task.sleep(for: .seconds(4))
            if undoLine == line { reaction = nil }
            try? await Task.sleep(for: .seconds(4))
            if undoLine == line { undoLine = nil; said = nil }
        }
    }

    private func undoBar(_ line: String) -> some View {
        HStack {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.go)
            Text("記録しました").font(Fonts.maru(14)).foregroundStyle(Palette.ink)
            Spacer()
            Button("取り消す") {
                undoLine = nil
                reaction = nil
                said = nil
                Task { await store.undo(me, line: line) }
            }
            .font(Fonts.button(14))
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 14).padding(.vertical, 8)
            .background(Palette.ink.opacity(0.08), in: Capsule())
            .buttonStyle(SquishStyle())
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(Palette.paper.opacity(0.9), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    /// ふつうが続いた数。途切れても責めない（「また きょうから」）
    private func streakLine(_ sp: Species) -> some View {
        let n = me.streak ?? 0
        let lastPoop = me.entries.first { $0.kind == "poop" }
        return HStack(spacing: 8) {
            Image(systemName: n > 0 ? "flame.fill" : "leaf").foregroundStyle(n > 0 ? sp.accent : Palette.inkSoft)
            if n > 0 {
                Text("ふつうのうんちが ").font(Fonts.button(14)) + Text("\(n)").font(Fonts.number(22)) + Text(" 回 つづいてる").font(Fonts.button(14))
            } else if lastPoop != nil {
                Text("また きょうから。あたたかさと お水を 見てね").font(Fonts.maru(13))
            } else {
                Text("うんちを 記録すると、ここで数えます").font(Fonts.maru(13))
            }
            Spacer()
        }
        .foregroundStyle(Palette.ink)
        .padding(.horizontal, 16).padding(.vertical, 12)
        .glass(radius: 20)
        .contentTransition(.numericText(value: Double(n)))
        .animation(.snappy, value: n)
    }

    // MARK: 最近の記録

    private var history: some View {
        VStack(alignment: .leading, spacing: 10) {
            GameText("さいきんの記録", size: 18).padding(.top, 6)
            if me.entries.isEmpty {
                Text("まだ記録がありません").font(Fonts.maru(13)).foregroundStyle(Palette.inkSoft)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .glass(radius: 18)
            }
            ForEach(Array(me.entries.enumerated()), id: \.offset) { _, e in
                HStack(alignment: .top, spacing: 12) {
                    VStack(spacing: 6) {
                        Text(e.label).font(Fonts.button(12)).foregroundStyle(Palette.ink)
                            .padding(.horizontal, 10).padding(.vertical, 5)
                            .background(chip(e), in: Capsule())
                        Text(e.dayLabel).font(Fonts.label(11, .semibold)).foregroundStyle(Palette.inkSoft)
                    }
                    .frame(width: 72)
                    Text(noteText(e)).font(Fonts.maru(14)).foregroundStyle(Palette.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(14)
                .glass(radius: 18)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.4, bounce: 0.2), value: me.entries)
    }

    private func noteText(_ e: LogEntry) -> String {
        let v = e.value.isEmpty ? "" : "\(e.value)\(e.unit)　"
        let note = e.note.replacingOccurrences(of: "（アプリ）", with: "").replacingOccurrences(of: "（本人）", with: "")
        return v + (note.isEmpty ? e.label : note)
    }

    private func chip(_ e: LogEntry) -> Color {
        switch e.kind {
        case "feed": Palette.go.opacity(0.28)
        case "poop", "urate": e.note.contains("ゆるい") || e.note.hasPrefix("下痢。") ? Palette.chill.opacity(0.45) : Palette.wood.opacity(0.4)
        case "refuse": Palette.inkSoft.opacity(0.2)
        case "shed": Palette.chill.opacity(0.45)
        case "weight": Palette.home
        default: Palette.sky
        }
    }
}

private struct Hop {
    var y: CGFloat = 0
    var squashX: CGFloat = 1
    var squashY: CGFloat = 1
}

/// ページの地：店の紙。上端だけ、その子の札の色の帯（ぼかさない。境目は焦げ茶の線）
private struct SheetFill: View {
    var species: Species

    var body: some View {
        ZStack(alignment: .top) {
            Palette.paper
            Canvas { g, size in
                var x: CGFloat = 38
                while x < size.width {
                    g.fill(Path(CGRect(x: x, y: 0, width: 1.5, height: size.height)), with: .color(Palette.line.opacity(0.7)))
                    x += 38
                }
            }
            species.cardColors[1].frame(height: 150)
                .overlay(alignment: .bottom) { Palette.outline.frame(height: 3) }
        }
    }
}
