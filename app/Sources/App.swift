import SwiftUI
import CoreText

@main
struct ReptilesCafeApp: App {
    @State private var store = Store()

    init() { FontBook.registerBundled(); Sfx.preload() }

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
