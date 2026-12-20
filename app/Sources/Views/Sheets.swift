import SwiftUI

/// 窓の外の景色と、母艦の住所と、ボタンの音
struct SettingsSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft = ""
    @AppStorage(Sfx.defaultsKey) private var sound = true

    var body: some View {
        NavigationStack {
            ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                // いちばん上：バーチャルケージの URL（歯車を押す目的の多くはこれ。半分のシートで見える所に、1 行で）
                LiveLink()
                // 次：開いた半分のシートの上に、うしろの店が見えているうちに選べる
                SceneryPicker()
                VStack(alignment: .leading, spacing: 8) {
                    Text("Mac の住所").font(Fonts.maru(15)).foregroundStyle(Palette.ink)
                    TextField("http://100.x.x.x:8831", text: $draft)
                        .font(Fonts.label(16, .semibold))
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding(14)
                        .background(Palette.paper, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    Text("家の Mac で動いている「見る口」（iot/view.py）。Tailscale の中だけで届きます")
                        .font(Fonts.maru(12)).foregroundStyle(Palette.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Toggle(isOn: $sound) {
                    Text("ボタンの音").font(Fonts.maru(15)).foregroundStyle(Palette.ink)
                }
                .tint(Palette.go)
                .onChange(of: sound) { _, on in if on { Sfx.play(.star) } }
                VStack(alignment: .leading, spacing: 6) {
                    Label("カメラは 見ている間だけ動きます", systemImage: "eye")
                    Label("映像は どこにも保存しません。音も取りません", systemImage: "nosign")
                    Label("エアコンは 最後に送った命令だけを出します", systemImage: "air.conditioner.horizontal")
                    Label("バーチャルケージの背景の写真：June Lennie（CC BY-SA 4.0）・John Coppi, CSIRO（CC BY 3.0）。Wikimedia Commons より",
                          systemImage: "photo")
                }
                .font(Fonts.maru(12)).foregroundStyle(Palette.inkSoft)
                .labelStyle(SmallIconLabel())
            }
            .padding(20)
            }
            .background(Palette.sky.ignoresSafeArea())
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        store.server = draft
                        Task { await store.refresh() }
                        dismiss()
                    }
                    .font(Fonts.maru(15))
                }
            }
        }
        .onAppear { draft = store.server }
        .presentationDetents([.medium, .large])
    }
}

/// バーチャルケージの URL（母艦の /live）。大きな画面のブラウザで開くと、ケージの代わりに全面で映る。
/// コピーして別の端末で開くのが主な使い方なので、URL の横にコピー・開く・送るを並べる（1 行に収める）
struct LiveLink: View {
    @Environment(Store.self) private var store
    @State private var copied = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("バーチャルケージの URL").font(Fonts.maru(15)).foregroundStyle(Palette.ink)
            if let url = store.livePageURL {
                HStack(spacing: 4) {
                    Text(url.absoluteString)
                        .font(Fonts.label(15, .semibold)).foregroundStyle(Palette.ink)
                        .textSelection(.enabled)
                        .lineLimit(1).minimumScaleFactor(0.6).truncationMode(.middle)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button {
                        UIPasteboard.general.url = url
                        copied += 1
                    } label: {
                        icon(copied > 0 ? "checkmark" : "doc.on.doc")
                    }
                    .buttonStyle(SquishStyle())
                    .sensoryFeedback(.success, trigger: copied)
                    .accessibilityLabel(copied > 0 ? "コピーしました" : "コピー")
                    Link(destination: url) { icon("safari") }.accessibilityLabel("開く")
                    ShareLink(item: url) { icon("square.and.arrow.up") }.accessibilityLabel("送る")
                }
                .padding(.leading, 14).padding(.trailing, 4).padding(.vertical, 4)
                .background(Palette.paper, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                Text(copied > 0 ? "コピーしました。大きな画面のブラウザに貼ると、全面にケージが映ります"
                                : "大きな画面のブラウザで開くと、全面にケージが映ります（Tailscale の中だけ）")
                    .font(Fonts.maru(12)).foregroundStyle(Palette.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.opacity)
                    .animation(.easeOut(duration: 0.2), value: copied)
            } else {
                Text("下の「Mac の住所」を入れると、ここに出ます")
                    .font(Fonts.maru(12)).foregroundStyle(Palette.inkSoft)
            }
        }
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 16, weight: .semibold)).foregroundStyle(Palette.ink)
            .frame(width: 44, height: 44)
            .contentTransition(.symbolEffect(.replace))
    }
}

/// 窓の外を選ぶ。押すとすぐ、うしろの店の窓が入れ替わる（シートは半分なので、上に店が見えている）。
/// 見本は、3匹のいる昼の店。選んだ1枚だけ枠と印が付き、少し前に出る
struct SceneryPicker: View {
    @AppStorage(Scenery.key) private var stored = Scenery.ny.rawValue
    @AppStorage(Scenery.dailyKey) private var daily = false

    var body: some View {
        let now = Scenery.current(stored, daily: daily)
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("まどのそと").font(Fonts.maru(15)).foregroundStyle(Palette.ink)
                Spacer()
                Text(daily ? "きょうは \(now.label)" : now.label)
                    .font(Fonts.maru(12)).foregroundStyle(Palette.inkSoft)
                    .contentTransition(.opacity)
            }
            HStack(spacing: 10) {
                ForEach(Scenery.allCases) { s in card(s, on: s == now) }
            }
            Toggle(isOn: Binding(get: { daily }, set: { v in
                UISelectionFeedbackGenerator().selectionChanged()
                withAnimation(.easeInOut(duration: 0.35)) { daily = v }
            })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("毎日 かわる").font(Fonts.maru(15)).foregroundStyle(Palette.ink)
                    Text("日づけが かわると、となりの けしきへ").font(Fonts.maru(12)).foregroundStyle(Palette.inkSoft)
                }
            }
            .tint(Palette.go)
            // 描き直す手がかりにした写真のクレジット（CC BY 2.0 は表示が条件。docs/design/view-references.md）
            Text("ハワイと エーゲ海の けしきは、写真を もとに 描きなおしました。ハワイ：[Prayitno](https://www.flickr.com/photos/34128007@N04/15625051226)／エーゲ海：[L’Orso Sul Monociclo](https://www.flickr.com/photos/45398432@N03/5543774891)（[CC BY 2.0](https://creativecommons.org/licenses/by/2.0/)）")
                .font(Fonts.maru(11)).foregroundStyle(Palette.inkSoft)
                .tint(Palette.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func card(_ s: Scenery, on: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return Button {
            guard !on || daily else { return }
            UISelectionFeedbackGenerator().selectionChanged()
            withAnimation(.spring(duration: 0.4, bounce: 0.25)) {
                daily = false
                stored = s.rawValue
            }
        } label: {
            VStack(spacing: 6) {
                Color.clear
                    .aspectRatio(360.0 / 564.0, contentMode: .fit)
                    .overlay { Image(s.thumb).resizable().scaledToFill() }
                    .clipShape(shape)
                    .overlay { shape.strokeBorder(on ? Palette.go : Palette.ink.opacity(0.1), lineWidth: on ? 3 : 1) }
                    .overlay(alignment: .topTrailing) {
                        if on {
                            Image(systemName: daily ? "calendar" : "checkmark")
                                .font(.system(size: 11, weight: .heavy))
                                .foregroundStyle(.white)
                                .frame(width: 22, height: 22)
                                .background(Palette.go, in: Circle())
                                .padding(6)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .shadow(color: .black.opacity(on ? 0.22 : 0.08), radius: on ? 8 : 3, y: on ? 4 : 2)
                    .scaleEffect(on ? 1 : 0.94)
                    .opacity(on ? 1 : 0.82)
                Text(s.label)
                    .font(Fonts.maru(13))
                    .foregroundStyle(on ? Palette.ink : Palette.inkSoft)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("まどのそと \(s.label)")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
