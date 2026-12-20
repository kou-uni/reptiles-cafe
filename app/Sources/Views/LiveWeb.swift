import SwiftUI
import WebKit
import Network

/// バーチャルケージ。母艦の /live をそのまま映す（背景の差し替えは、そのページが端末の GPU で行う）。
/// 触れない窓（タップは外の SwiftUI が受ける）。画面から消えると読み込みを捨てる＝カメラの流れも切れる
struct LiveWeb: UIViewRepresentable {
    enum Status: Equatable { case connecting, live, trouble(String) }

    var url: URL
    var onState: (Status) -> Void = { _ in }

    func makeCoordinator() -> Coordinator { Coordinator(onState) }

    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.userContentController.add(context.coordinator, name: "live")
        cfg.websiteDataStore = .nonPersistent()   // 何も残さない
        let w = WKWebView(frame: .zero, configuration: cfg)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.scrollView.backgroundColor = .clear
        w.scrollView.isScrollEnabled = false
        w.scrollView.contentInsetAdjustmentBehavior = .never
        w.isUserInteractionEnabled = false
        w.navigationDelegate = context.coordinator
        context.coordinator.loaded = url
        w.load(URLRequest(url: url))
        return w
    }

    func updateUIView(_ w: WKWebView, context: Context) {
        context.coordinator.onState = onState
        if context.coordinator.loaded != url {
            context.coordinator.loaded = url
            onState(.connecting)
            w.load(URLRequest(url: url))
        }
    }

    static func dismantleUIView(_ w: WKWebView, coordinator: Coordinator) {
        w.stopLoading()
        w.loadHTMLString("", baseURL: nil)   // ページを捨てて、映像の流れを切る
        w.configuration.userContentController.removeScriptMessageHandler(forName: "live")
    }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        var onState: (Status) -> Void
        var loaded: URL?
        init(_ onState: @escaping (Status) -> Void) { self.onState = onState }

        func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
            guard let s = m.body as? String else { return }
            onState(s == "live" ? .live : .trouble(s))
        }

        func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) {
            onState(.trouble("Mac に とどかない"))
        }

        func webView(_ w: WKWebView, didFail n: WKNavigation!, withError e: Error) {
            onState(.trouble("Mac に とどかない"))
        }
    }
}

/// いまの回線がモバイル（従量）か。横の全画面は、Wi-Fi なら滑らかな映像、モバイルなら軽い映像にする
@MainActor
enum Metered {
    private static let monitor: NWPathMonitor = {
        let m = NWPathMonitor()
        m.start(queue: .global(qos: .utility))
        return m
    }()
    static var now: Bool { monitor.currentPath.isExpensive }
    static func warm() { _ = monitor }
}
