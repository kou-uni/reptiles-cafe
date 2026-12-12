import SwiftUI
import CoreText

@main
struct ReptilesCafeApp: App {
    @State private var store = Store()

    init() {
        FontBook.registerBundled()
        // 効果音の読み込み（0.15秒ほど）は裏で。最初の画面を待たせない（鳴らす側は鍵で待つ）
        DispatchQueue.global(qos: .userInitiated).async { Sfx.preload() }
    }

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environment(store)
                .tint(Palette.ink)
        }
    }
}

/// 同梱した書体（Resources/Fonts の .ttf／.otf。SIL OFL）を起動時に登録する。Info.plist に並べなくて済む
enum FontBook {
    static func registerBundled() {
        for ext in ["ttf", "otf"] {
            for url in Bundle.main.urls(forResourcesWithExtension: ext, subdirectory: nil) ?? [] {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
    }
}
