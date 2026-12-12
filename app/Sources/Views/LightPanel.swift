import SwiftUI

/// 照明（2026-12-12 本人「夜に様子見たりするために」）。いちばん下に置く。
/// つけたら母艦が決まった分数で自動で消す（爬虫類の夜を明るくしっぱなしにしない）。確認は出さない。
/// つけたらそのまま上のカメラへ送れるように「カメラで見る」を出す
struct LightPanel: View {
    @Environment(Store.self) private var store
    @Environment(\.colorScheme) private var scheme
    var look: () -> Void
    @State private var picking = false

    var body: some View {
        let light = store.env?.light
        let on = light?.on ?? false
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "moon.stars.fill").font(.system(size: 16, weight: .bold))
                SectionTitle(text: "照明")
                Spacer()
                if light?.ready == true {
                    Button("選び直す") { picking = true }
                        .font(Fonts.maru(12)).foregroundStyle(Palette.inkSoft)
                }
            }
            .foregroundStyle(Palette.ink)

            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(on ? Palette.lamp : Palette.paper)
                        .shadow(color: on ? Palette.lamp.opacity(0.9) : .clear, radius: 16)
                    Image(systemName: on ? "lightbulb.max.fill" : "lightbulb")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(on ? Palette.woodDark : Palette.inkSoft)
                        .symbolEffect(.bounce, value: on)
                }
                .frame(width: 54, height: 54)
                VStack(alignment: .leading, spacing: 3) {
                    Text(light?.ready == false ? "まだ つながっていません" : on ? "ついているはず" : "消えている")
                        .font(Fonts.maru(17)).foregroundStyle(Palette.ink)
                    if on, let off = light?.offDate {
                        TimelineView(.periodic(from: .now, by: 1)) { ctx in
                            Text("あと \(Self.left(off, ctx.date)) で 自動で消えます")
                                .font(Fonts.maru(12)).foregroundStyle(Palette.inkSoft)
                                .monospacedDigit()
                        }
                    } else {
                        Text(light?.ready == false ? "下の「照明を選ぶ」から、部屋の照明を1つ選んでください"
                             : "つけると \(light?.autoOffMinutes ?? 10)分で 自動で消えます")
                            .font(Fonts.maru(12)).foregroundStyle(Palette.inkSoft)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(12)
            .background((on ? Palette.lamp : Palette.paper).opacity(0.6),
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .environment(\.colorScheme, on ? .light : scheme)   // 灯りの地の上は、夜でも墨の字
            .animation(.snappy, value: on)

            if light?.ready == false {
                button("照明を選ぶ", "list.bullet", Palette.lamp, ink: Palette.sumi) { picking = true }
                    .disabled(store.failing && !store.demo)
            }

            HStack(spacing: 10) {
                if on {
                    button("カメラで見る", "eye.fill", Palette.dusk, action: look)
                    button("消す", "lightbulb.slash.fill", Palette.paper) { Task { await store.light("off") } }
                } else {
                    button("つけて様子を見る", "lightbulb.max.fill", Palette.lamp, ink: Palette.sumi) {
                        Task {
                            await store.light("on")
                            if store.env?.light?.on == true { look() }
                        }
                    }
                }
            }
            .disabled(store.sending || light?.ready != true || (store.failing && !store.demo))
            .opacity(light?.ready == false ? 0.45 : 1)

            Text("夜の明かりは あの子たちの眠りを じゃまするので、見たら すぐ消えるようにしています。赤外線で送るので、ついたかどうかは カメラで確かめてね")
                .font(Fonts.maru(11)).foregroundStyle(Palette.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .glass()
        .sensoryFeedback(.impact(weight: .medium), trigger: on)
        .sheet(isPresented: $picking) { LightPicker() }
    }

    static func left(_ off: Date, _ now: Date) -> String {
        let s = max(0, Int(off.timeIntervalSince(now)))
        return s >= 60 ? "\(s / 60)分\(String(format: "%02d", s % 60))秒" : "\(s)秒"
    }

    private func button(_ title: String, _ icon: String, _ fill: Color, ink: Color = Palette.ink, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 14, weight: .bold))
                Text(title).font(Fonts.maru(15))
            }
            .foregroundStyle(ink)   // 灯りの色は昼夜とも明るいので、字は墨で
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(fill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(SquishStyle())
    }
}

/// 照明を選ぶ。SwitchBot のハブに登録してあるリモコンの一覧から1つ。選んだ ID は Mac に置く（アプリには持たない）
private struct LightPicker: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var reply: RemotesReply?
    @State private var loading = true
    @State private var chosen: String?

    var body: some View {
        NavigationStack {
            List {
                if loading {
                    HStack { ProgressView(); Text("ハブに聞いています…").font(Fonts.maru(14)) }
                } else if let r = reply, r.ok {
                    Section {
                        ForEach(r.remotes, id: \.id) { rm in
                            Button { Task { await pick(rm) } } label: { row(rm, current: r.current) }
                                .disabled(chosen != nil)
                        }
                    } footer: {
                        Text("照明らしいものを上に並べています。選ぶと「つけて様子を見る」が使えます")
                            .font(Fonts.maru(11))
                    }
                } else {
                    Text(reply?.message ?? "Mac に とどきませんでした").font(Fonts.maru(14)).foregroundStyle(Palette.inkSoft)
                }
            }
            .navigationTitle("照明を選ぶ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("閉じる") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
        .sensoryFeedback(.success, trigger: chosen)
        .task {
            reply = await store.remotes()
            loading = false
        }
    }

    private func row(_ rm: Remote, current: String?) -> some View {
        HStack(spacing: 12) {
            Image(systemName: rm.looksLikeLight ? "lightbulb.fill" : "dot.radiowaves.left.and.right")
                .foregroundStyle(rm.looksLikeLight ? Palette.woodDark : Palette.inkSoft)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(rm.name).font(Fonts.maru(15)).foregroundStyle(Palette.ink)
                Text(rm.type).font(Fonts.label(11, .regular)).foregroundStyle(Palette.inkSoft)
            }
            Spacer()
            if chosen == rm.id {
                ProgressView()
            } else if current == rm.id {
                Text("いまの照明").font(Fonts.maru(11)).foregroundStyle(Palette.go)
            }
        }
    }

    private func pick(_ rm: Remote) async {
        chosen = rm.id
        await store.registerLight(rm.id)
        try? await Task.sleep(for: .milliseconds(300))
        dismiss()
    }
}
