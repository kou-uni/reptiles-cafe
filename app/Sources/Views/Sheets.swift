import SwiftUI

/// 1匹の最近の記録
struct AnimalSheet: View {
    @Environment(Store.self) private var store
    var animal: Animal

    var body: some View {
        let sp = animal.kind
        ScrollView {
            VStack(spacing: 18) {
                Critter(species: sp, mood: store.status.mood, size: 170)
                    .padding(.top, 26)
                VStack(spacing: 4) {
                    Text(animal.name).font(Fonts.maru(30)).foregroundStyle(Palette.ink)
                    Text(animal.species).font(Fonts.maru(13)).foregroundStyle(Palette.inkSoft)
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text("さいきんの記録").font(Fonts.maru(15)).foregroundStyle(Palette.ink)
                    if animal.recent.isEmpty {
                        Text("まだ記録がありません").font(Fonts.maru(13)).foregroundStyle(Palette.inkSoft)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .background(Palette.paper.opacity(0.8), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    ForEach(animal.recent, id: \.self) { e in
                        HStack(alignment: .top, spacing: 12) {
                            VStack(spacing: 6) {
                                Text(e.label).font(Fonts.maru(12)).foregroundStyle(Palette.ink)
                                    .padding(.horizontal, 10).padding(.vertical, 5)
                                    .background(chip(e.kind), in: Capsule())
                                Text(e.dayLabel).font(Fonts.label(11, .semibold)).foregroundStyle(Palette.inkSoft)
                            }
                            .frame(width: 64)
                            Text(noteText(e)).font(Fonts.maru(14)).foregroundStyle(Palette.ink)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(14)
                        .background(Palette.paper.opacity(0.8), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
        }
        .scrollIndicators(.hidden)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(sp.tint)
        .presentationCornerRadius(34)
    }

    private func noteText(_ e: LogEntry) -> String {
        let v = e.value.isEmpty ? "" : "\(e.value)\(e.unit)　"
        return v + (e.note.isEmpty ? e.label : e.note)
    }

    private func chip(_ kind: String) -> Color {
        switch kind {
        case "feed": Palette.go.opacity(0.28)
        case "poop", "urate": Palette.wood.opacity(0.4)
        case "shed": Palette.chill.opacity(0.45)
        case "weight": Palette.home
        default: Palette.sky
        }
    }
}

/// 母艦の住所だけ
struct SettingsSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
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
                VStack(alignment: .leading, spacing: 6) {
                    Label("カメラは 見ている間だけ動きます", systemImage: "eye")
                    Label("映像は どこにも保存しません。音も取りません", systemImage: "nosign")
                    Label("エアコンは 最後に送った命令だけを出します", systemImage: "air.conditioner.horizontal")
                }
                .font(Fonts.maru(12)).foregroundStyle(Palette.inkSoft)
                .labelStyle(SmallIconLabel())
                Spacer()
            }
            .padding(20)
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
        .presentationDetents([.medium])
    }
}
