import SwiftUI

@main
struct ReptilesCafeApp: App {
    @State private var store = Store()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environment(store)
                .tint(Palette.ink)
        }
    }
}
