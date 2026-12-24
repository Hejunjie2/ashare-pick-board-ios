import SwiftUI
import WebKit

extension UIColor {
    static let boardBg = UIColor(red: 11/255, green: 18/255, blue: 32/255, alpha: 1)
}

struct BoardView: View {
    @ObservedObject var model: BoardModel

    var body: some View {
        ZStack(alignment: .top) {
            Color(red: 11/255, green: 18/255, blue: 32/255)
                .ignoresSafeArea()

            BoardWebView(model: model)
                .ignoresSafeArea(.container, edges: .bottom)

            if model.isLoading && !model.offline {
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(.white)
                    .padding(.top, 140)
            }

            if model.offline {
                offlineBanner
            }
        }
        .preferredColorScheme(.dark)
    }

    private var offlineBanner: some View {
        Button {
            model.retry()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "wifi.exclamationmark")
                Text("离线快照 · 点此重新连接")
            }
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Color(red: 0.96, green: 0.73, blue: 0.26))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Color(red: 0.08, green: 0.12, blue: 0.2).opacity(0.96))
            .clipShape(Capsule())
            .overlay(
                Capsule().stroke(
                    Color(red: 0.96, green: 0.73, blue: 0.26).opacity(0.35),
                    lineWidth: 1
                )
            )
        }
        .buttonStyle(.plain)
        .padding(.top, 4)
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
