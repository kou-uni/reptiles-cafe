import SwiftUI

/// 母艦の住所だけ
struct SettingsSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft = ""
    @AppStorage(Sfx.defaultsKey) private var sound = true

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
                Toggle(isOn: $sound) {
                    Text("ボタンの音").font(Fonts.maru(15)).foregroundStyle(Palette.ink)
                }
                .tint(Palette.go)
                .onChange(of: sound) { _, on in if on { Sfx.play(.star) } }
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
