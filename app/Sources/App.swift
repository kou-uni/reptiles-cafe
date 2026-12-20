import SwiftUI
import CoreText

@main
struct ReptilesCafeApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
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

/// 画面の向き。ふだんは縦だけ。ケージを横の全画面で見ている間だけ横にする
final class AppDelegate: NSObject, UIApplicationDelegate {
    static var mask: UIInterfaceOrientationMask = .portrait

    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        Self.mask
    }
}

@MainActor
enum Orientation {
    /// 向きを決めて、すぐその向きに回す
    static func lock(_ mask: UIInterfaceOrientationMask) {
        AppDelegate.mask = mask
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else { return }
        var vc = scene.keyWindow?.rootViewController
        while let v = vc {
            v.setNeedsUpdateOfSupportedInterfaceOrientations()
            vc = v.presentedViewController
        }
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: mask)) { _ in }
    }
}
