import SwiftUI
import WebKit

extension UIColor {
    static let boardBg = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 5/255, green: 8/255, blue: 15/255, alpha: 1)
            : UIColor(red: 237/255, green: 242/255, blue: 251/255, alpha: 1)
    }
}

struct BoardView: View {
    @ObservedObject var model: BoardModel

    var body: some View {
        ZStack(alignment: .top) {
            Color(UIColor.boardBg)
                .ignoresSafeArea()

            BoardWebView(model: model)
                .ignoresSafeArea(.container, edges: .bottom)

            if model.isLoading && !model.offline {
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(Color.primary.opacity(0.75))
                    .padding(.top, 140)
            }

            if model.offline {
                offlineBanner
            }
        }
    }

    private var offlineBanner: some View {
        Button {
            model.retry()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "wifi.exclamationmark")
                Text("离线快照 · 点此重新连接")
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Color(UIColor { trait in
                trait.userInterfaceStyle == .dark
                    ? UIColor(red: 0.97, green: 0.77, blue: 0.37, alpha: 1)
                    : UIColor(red: 0.56, green: 0.36, blue: 0.00, alpha: 1)
            }))
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(
                Capsule().stroke(Color.primary.opacity(0.12), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.18), radius: 12, x: 0, y: 6)
        }
        .buttonStyle(.plain)
        .padding(.top, 6)
    }
}

struct BoardWebView: UIViewRepresentable {
    @ObservedObject var model: BoardModel

    func makeCoordinator() -> Coordinator {
        Coordinator(model: model)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.defaultWebpagePreferences.allowsContentJavaScript = true

        // 玻璃主题注入层：在页面自身 CSS 之后生效（样式表内部全部使用 !important 覆盖）
        if let css = BoardWebView.loadGlassCSS(), let js = BoardWebView.makeGlassScript(css: css) {
            config.userContentController.addUserScript(
                WKUserScript(source: js, injectionTime: .atDocumentStart, forMainFrameOnly: true)
            )
        }

        let wv = WKWebView(frame: .zero, configuration: config)
        wv.isOpaque = false
        wv.backgroundColor = .boardBg
        wv.scrollView.backgroundColor = .boardBg
        wv.navigationDelegate = context.coordinator
        wv.allowsBackForwardNavigationGestures = false
        context.coordinator.webView = wv
        model.reloadRemote = { [weak coordinator = context.coordinator] in
            coordinator?.loadRemote()
        }
        context.coordinator.loadRemote()
        return wv
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    private static func loadGlassCSS() -> String? {
        guard let url = Bundle.main.url(forResource: "glass", withExtension: "css"),
              let css = try? String(contentsOf: url, encoding: .utf8),
              !css.isEmpty else { return nil }
        return css
    }

    private static func makeGlassScript(css: String) -> String? {
        guard let data = try? JSONEncoder().encode(css),
              let json = String(data: data, encoding: .utf8) else { return nil }
        return """
        (function () {
          var css = \(json);
          function apply() {
            if (document.getElementById('xg-glass')) return;
            var s = document.createElement('style');
            s.id = 'xg-glass';
            s.textContent = css;
            (document.head || document.documentElement).appendChild(s);
          }
          apply();
          document.addEventListener('DOMContentLoaded', apply, { once: true });
        })();
        """
    }
}

extension BoardWebView {
    final class Coordinator: NSObject, WKNavigationDelegate {
        private let model: BoardModel
        weak var webView: WKWebView?
        private let remoteURL = URL(string: "https://ashare-pick-board.app.workbuddy.host/?sharecode=URLHRBXAO4")!
        private let originURL = URL(string: "https://ashare-pick-board.app.workbuddy.host/")!
        private var showingSnapshot = false

        init(model: BoardModel) {
            self.model = model
            super.init()
        }

        func loadRemote() {
            showingSnapshot = false
            DispatchQueue.main.async {
                self.model.offline = false
                self.model.isLoading = true
            }
            var request = URLRequest(url: remoteURL)
            request.cachePolicy = .reloadRevalidatingCacheData
            request.timeoutInterval = 15
            webView?.load(request)
        }

        func loadSnapshot() {
            guard !showingSnapshot else { return }
            showingSnapshot = true
            guard let file = Bundle.main.url(forResource: "board", withExtension: "html"),
                  let html = try? String(contentsOf: file, encoding: .utf8) else {
                DispatchQueue.main.async {
                    self.model.offline = true
                    self.model.isLoading = false
                }
                return
            }
            webView?.loadHTMLString(html, baseURL: originURL)
            DispatchQueue.main.async {
                self.model.offline = true
                self.model.isLoading = false
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async { self.model.isLoading = false }
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            handleFailure(error)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            handleFailure(error)
        }

        private func handleFailure(_ error: Error) {
            let ns = error as NSError
            if ns.domain == NSURLErrorDomain && ns.code == NSURLErrorCancelled { return }
            if showingSnapshot { return }
            loadSnapshot()
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if let url = navigationAction.request.url, let scheme = url.scheme?.lowercased(),
               ["http", "https", "about", "data", "blob"].contains(scheme) {
                decisionHandler(.allow)
                return
            }
            decisionHandler(.cancel)
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            if showingSnapshot {
                showingSnapshot = false
                loadSnapshot()
            } else {
                loadRemote()
            }
        }
    }
}
