import SwiftUI
import WebKit

private let rootURL = URL(string: "https://researcher.tail477da1.ts.net")!

struct ContentView: View {
    @State private var isLoading = true
    @State private var hasLoadedOnce = false
    @State private var loadError: String?
    @State private var isDark = false
    @State private var reloadTrigger = UUID()

    var body: some View {
        ZStack {
            (isDark ? Color(red: 0.07, green: 0.08, blue: 0.11) : Color(red: 0.957, green: 0.949, blue: 0.980))
                .ignoresSafeArea()

            ResearcherWebView(
                url: rootURL,
                reloadTrigger: reloadTrigger,
                onStart: {
                    loadError = nil
                    isLoading = true
                },
                onFinish: {
                    isLoading = false
                    hasLoadedOnce = true
                },
                onFail: { message in
                    isLoading = false
                    loadError = message
                },
                onThemeChange: { dark in
                    isDark = dark
                }
            )
            .ignoresSafeArea(.container, edges: .bottom)

            if let error = loadError {
                OfflineOverlay(
                    message: error,
                    isDark: isDark,
                    onRetry: {
                        loadError = nil
                        isLoading = true
                        reloadTrigger = UUID()
                    }
                )
            } else if isLoading && !hasLoadedOnce {
                SplashOverlay()
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(isDark ? .dark : .light)
        .animation(.easeOut(duration: 0.25), value: isLoading)
    }
}

private struct SplashOverlay: View {
    var body: some View {
        ZStack {
            Color(red: 0.957, green: 0.949, blue: 0.980).ignoresSafeArea()
            VStack(spacing: 18) {
                Image("LaunchLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 88, height: 88)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .shadow(color: .black.opacity(0.08), radius: 14, y: 6)
                ProgressView()
                    .tint(Color(red: 0.24, green: 0.36, blue: 0.88))
            }
        }
    }
}

private struct OfflineOverlay: View {
    let message: String
    let isDark: Bool
    let onRetry: () -> Void

    var body: some View {
        ZStack {
            (isDark ? Color(red: 0.07, green: 0.08, blue: 0.11) : Color(red: 0.957, green: 0.949, blue: 0.980))
                .ignoresSafeArea()
            VStack(spacing: 16) {
                Image("LaunchLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 68, height: 68)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                Text("Researcher Unreachable")
                    .font(.headline)
                Text("Turn on Tailscale to reach researcher.tail477da1.ts.net, then tap Retry.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button(action: onRetry) {
                    Text("Retry")
                        .fontWeight(.semibold)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 11)
                        .background(Color(red: 0.24, green: 0.36, blue: 0.88))
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }
                .padding(.top, 4)
            }
            .padding(28)
            .frame(maxWidth: 340)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(24)
        }
    }
}

private struct ResearcherWebView: UIViewRepresentable {
    let url: URL
    let reloadTrigger: UUID
    let onStart: () -> Void
    let onFinish: () -> Void
    let onFail: (String) -> Void
    let onThemeChange: (Bool) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onStart: onStart, onFinish: onFinish, onFail: onFail, onThemeChange: onThemeChange)
    }

    func makeUIView(context: Context) -> WKWebView {
        let contentController = WKUserContentController()
        contentController.add(context.coordinator, name: "themeSync")

        let themeScript = """
        (function(){
          function push(){
            try {
              var dark = document.documentElement.dataset.mode === 'dark' || localStorage.getItem('rw.theme') === 'dark';
              window.webkit.messageHandlers.themeSync.postMessage(dark ? 'dark' : 'light');
            } catch(e){}
          }
          push();
          new MutationObserver(push).observe(document.documentElement, {attributes: true, attributeFilter: ['data-mode']});
          window.addEventListener('storage', push);
        })();
        """
        contentController.addUserScript(WKUserScript(source: themeScript, injectionTime: .atDocumentEnd, forMainFrameOnly: true))

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.userContentController = contentController
        config.allowsInlineMediaPlayback = true

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        webView.scrollView.contentInsetAdjustmentBehavior = .automatic

        let refresh = UIRefreshControl()
        refresh.addTarget(context.coordinator, action: #selector(Coordinator.handleRefresh(_:)), for: .valueChanged)
        webView.scrollView.refreshControl = refresh
        context.coordinator.webView = webView

        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        if context.coordinator.lastReload != reloadTrigger {
            context.coordinator.lastReload = reloadTrigger
            webView.load(URLRequest(url: url))
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        weak var webView: WKWebView?
        var lastReload: UUID?
        let onStart: () -> Void
        let onFinish: () -> Void
        let onFail: (String) -> Void
        let onThemeChange: (Bool) -> Void

        init(onStart: @escaping () -> Void, onFinish: @escaping () -> Void, onFail: @escaping (String) -> Void, onThemeChange: @escaping (Bool) -> Void) {
            self.onStart = onStart
            self.onFinish = onFinish
            self.onFail = onFail
            self.onThemeChange = onThemeChange
        }

        @objc func handleRefresh(_ sender: UIRefreshControl) {
            webView?.reload()
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.name == "themeSync", let val = message.body as? String {
                DispatchQueue.main.async {
                    self.onThemeChange(val == "dark")
                }
            }
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            DispatchQueue.main.async { self.onStart() }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            webView.scrollView.refreshControl?.endRefreshing()
            webView.evaluateJavaScript("document.documentElement.dataset.mode === 'dark' || localStorage.getItem('rw.theme') === 'dark'") { res, _ in
                if let dark = res as? Bool {
                    DispatchQueue.main.async { self.onThemeChange(dark) }
                }
            }
            DispatchQueue.main.async { self.onFinish() }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            webView.scrollView.refreshControl?.endRefreshing()
            if (error as NSError).code == NSURLErrorCancelled { return }
            DispatchQueue.main.async { self.onFail(error.localizedDescription) }
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            webView.scrollView.refreshControl?.endRefreshing()
            if (error as NSError).code == NSURLErrorCancelled { return }
            DispatchQueue.main.async { self.onFail(error.localizedDescription) }
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let target = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }
            let scheme = target.scheme?.lowercased() ?? ""
            if scheme == "http" || scheme == "https" {
                if target.host?.lowercased() != rootURL.host?.lowercased() {
                    UIApplication.shared.open(target)
                    decisionHandler(.cancel)
                    return
                }
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let target = navigationAction.request.url {
                if target.host?.lowercased() == rootURL.host?.lowercased() {
                    webView.load(URLRequest(url: target))
                } else {
                    UIApplication.shared.open(target)
                }
            }
            return nil
        }
    }
}
