import UIKit
import WebKit

class BrowserViewController: UIViewController, WKNavigationDelegate, WKUIDelegate, UITextFieldDelegate {
    var webView: WKWebView!
    var urlBar = UITextField()
    var topStack: UIStackView!
    var bottomBar: UIView!
    var webConstraints: [NSLayoutConstraint] = []
    var incognito = false
    var desktop = false
    var jumpTimes: [Date] = []
    var backStuck = 0
    let homeURL = URL(string: "https://cn.bing.com/")!
    let searchURL = "https://cn.bing.com/search?q="

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        buildWebView()
        buildBars()
        webView.load(URLRequest(url: homeURL))
    }

    func buildWebView() {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        if incognito {
            config.websiteDataStore = .nonPersistent()
        }
        AdBlock.install(config)
        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.pinchGestureRecognizer?.isEnabled = true
        applyUA()
        view.addSubview(webView)
    }

    func applyUA() {
        webView.customUserAgent = desktop
            ? "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.4 Safari/605.1.15"
            : nil
    }

    func buildBars() {
        // 顶部工具栏
        let top = UIStackView()
        top.axis = .horizontal
        top.distribution = .fillEqually
        top.spacing = 6
        let items: [(String, Selector)] = [
            ("←", #selector(goBack)), ("→", #selector(goForward)),
            ("↻", #selector(reload)), ("⌂", #selector(goHome)),
            ("⬇", #selector(openDownloads)), (incognito ? "◉" : "○", #selector(toggleIncognito)),
            ("⋯", #selector(openMenu))]
        for (t, s) in items {
            let b = UIButton(type: .system)
            b.setTitle(t, for: .normal)
            b.setTitleColor(.black, for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: 17)
            b.backgroundColor = .white
            UI.round(b, r: 16, border: true)
            b.addTarget(self, action: s, for: .touchUpInside)
            top.addArrangedSubview(b)
        }
        view.addSubview(top)
        topStack = top
        top.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            top.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 6),
            top.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
            top.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8),
            top.heightAnchor.constraint(equalToConstant: 38)])

        // 底部地址栏：黑色描边圆角药丸 + 黑色「前往」
        let bottom = UIView()
        bottom.backgroundColor = .white
        view.addSubview(bottom)
        bottomBar = bottom
        urlBar.placeholder = "搜索或输入网址"
        urlBar.font = .systemFont(ofSize: 14)
        urlBar.borderStyle = .none
        urlBar.backgroundColor = .white
        urlBar.returnKeyType = .go
        urlBar.delegate = self
        urlBar.autocapitalizationType = .none
        urlBar.autocorrectionType = .no
        UI.round(urlBar, r: 21, border: true)
        urlBar.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 1))
        urlBar.leftViewMode = .always
        let go = UI.blackButton("前往")
        go.addTarget(self, action: #selector(goTapped), for: .touchUpInside)
        bottom.addSubview(urlBar)
        bottom.addSubview(go)
        bottom.translatesAutoresizingMaskIntoConstraints = false
        urlBar.translatesAutoresizingMaskIntoConstraints = false
        go.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            bottom.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bottom.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bottom.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            bottom.heightAnchor.constraint(equalToConstant: 56),
            urlBar.leadingAnchor.constraint(equalTo: bottom.leadingAnchor, constant: 10),
            urlBar.centerYAnchor.constraint(equalTo: bottom.centerYAnchor),
            urlBar.heightAnchor.constraint(equalToConstant: 42),
            go.leadingAnchor.constraint(equalTo: urlBar.trailingAnchor, constant: 8),
            go.trailingAnchor.constraint(equalTo: bottom.trailingAnchor, constant: -10),
            go.centerYAnchor.constraint(equalTo: bottom.centerYAnchor),
            go.widthAnchor.constraint(equalToConstant: 64),
            go.heightAnchor.constraint(equalToConstant: 42)])
        layoutWebView()
    }

    /// webView 的四边约束独立管理：无痕重建 webView 后重新挂约束。
    func layoutWebView() {
        NSLayoutConstraint.deactivate(webConstraints)
        webView.translatesAutoresizingMaskIntoConstraints = false
        webConstraints = [
            webView.topAnchor.constraint(equalTo: topStack.bottomAnchor, constant: 6),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: bottomBar.topAnchor)]
        NSLayoutConstraint.activate(webConstraints)
    }

    // MARK: 导航
    @objc func goBack() {
        let before = webView.url?.absoluteString
        webView.goBack()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak self] in
            guard let self = self else { return }
            if self.webView.url?.absoluteString == before {
                self.backStuck += 1
                if self.backStuck >= 3 {
                    self.backStuck = 0
                    self.webView.stopLoading()
                    self.webView.load(URLRequest(url: self.homeURL))
                    self.toast("返回被网页劫持，已回到主页")
                }
            } else { self.backStuck = 0 }
        }
    }
    @objc func goForward() { webView.goForward() }
    @objc func reload() { webView.reload() }
    @objc func goHome() {
        webView.load(URLRequest(url: homeURL))
        urlBar.text = ""
    }
    @objc func goTapped() { loadInput() }
    func textFieldShouldReturn(_ tf: UITextField) -> Bool { loadInput(); return true }
    func loadInput() {
        urlBar.resignFirstResponder()
        var s = (urlBar.text ?? "").trimmingCharacters(in: .whitespaces)
        guard !s.isEmpty else { return }
        if !s.contains("://") {
            if s.contains(".") && !s.contains(" ") { s = "https://" + s }
            else { s = searchURL + (s.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? s) }
        }
        if let u = URL(string: s) { webView.load(URLRequest(url: u)) }
    }
    @objc func toggleIncognito() {
        incognito.toggle()
        let old = webView
        buildWebView()
        old?.removeFromSuperview()
        view.sendSubviewToBack(webView)
        layoutWebView()
        webView.load(URLRequest(url: homeURL))
        toast(incognito ? "无痕模式：不记录历史" : "已退出无痕模式")
        // 重建顶栏无痕标识
        if let top = view.subviews.compactMap({ $0 as? UIStackView }).first,
           let b = top.arrangedSubviews[safe: 5] as? UIButton {
            b.setTitle(incognito ? "◉" : "○", for: .normal)
        }
    }
    @objc func openDownloads() {
        present(UINavigationController(rootViewController: DownloadsViewController()), animated: true)
    }
    @objc func openMenu() {
        let overlay = UIView(frame: view.bounds)
        overlay.backgroundColor = UIColor.black.withAlphaComponent(0.35)
        let card = UIView()
        card.backgroundColor = .white
        UI.round(card, r: 24)
        overlay.addSubview(card)
        let rows: [(String, () -> Void)] = [
            ("历史记录", { [weak self] in self?.present(UINavigationController(rootViewController: HistoryViewController()), animated: true) }),
            ("小说模式", { [weak self] in self?.openNovel() }),
            ("提取视频", { [weak self] in self?.openVideo() }),
            ("独享模式", { [weak self] in self?.openWatch() }),
            ("收藏当前页", { [weak self] in self?.bookmark() }),
            (desktop ? "电脑模式：开" : "电脑模式：关", { [weak self] in
                guard let self = self else { return }
                self.desktop.toggle(); self.applyUA(); self.webView.reload()
                self.toast(self.desktop ? "已切换电脑模式" : "已切换手机模式") }),
            ("清除缓存与 Cookie", { [weak self] in
                WKWebsiteDataStore.default().removeData(
                    ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(),
                    modifiedSince: Date(timeIntervalSince1970: 0)) { }
                self?.toast("已清除") })]
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 10
        for (title, act) in rows {
            let b = UIButton(type: .system)
            b.setTitle(title, for: .normal)
            b.setTitleColor(.black, for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
            b.contentHorizontalAlignment = .left
            b.titleEdgeInsets = UIEdgeInsets(top: 0, left: 18, bottom: 0, right: 18)
            b.backgroundColor = .white
            UI.round(b, r: 18, border: true)
            b.heightAnchor.constraint(equalToConstant: 46).isActive = true
            b.addAction(UIAction { _ in
                overlay.removeFromSuperview()
                act()
            }, for: .touchUpInside)
            stack.addArrangedSubview(b)
        }
        card.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            card.leadingAnchor.constraint(equalTo: overlay.leadingAnchor, constant: 16),
            card.trailingAnchor.constraint(equalTo: overlay.trailingAnchor, constant: -16),
            card.centerYAnchor.constraint(equalTo: overlay.centerYAnchor),
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 18),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -18),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16)])
        overlay.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(dismissOverlay(_:))))
        view.addSubview(overlay)
    }
    @objc func dismissOverlay(_ g: UITapGestureRecognizer) {
        g.view?.removeFromSuperview()
    }
    func bookmark() {
        guard let u = webView.url?.absoluteString, u.hasPrefix("http") else {
            toast("当前页不可收藏"); return
        }
        let ok = Store.addBookmark(title: webView.title ?? u, url: u)
        toast(ok ? "已收藏" : "已在书签中")
    }
    func openNovel() {
        guard let u = webView.url else { return }
        let vc = NovelViewController(url: u)
        present(UINavigationController(rootViewController: vc), animated: true)
    }
    func openVideo() {
        guard webView.url != nil else { return }
        let vc = VideoViewController(source: webView)
        present(UINavigationController(rootViewController: vc), animated: true)
    }
    func openWatch() {
        guard webView.url != nil else { return }
        let vc = WatchViewController(source: webView)
        present(UINavigationController(rootViewController: vc), animated: true)
    }
    func toast(_ s: String) {
        let l = UI.label(s, size: 13, color: .white)
        l.backgroundColor = UIColor.black.withAlphaComponent(0.85)
        l.textAlignment = .center
        UI.round(l, r: 16)
        l.numberOfLines = 2
        view.addSubview(l)
        l.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            l.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            l.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -70),
            l.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -40)])
        l.layoutIfNeeded()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { l.removeFromSuperview() }
    }

    // MARK: WKNavigationDelegate
    func webView(_ w: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        let now = Date()
        jumpTimes.append(now)
        jumpTimes.removeAll { now.timeIntervalSince($0) > 3 }
        if jumpTimes.count >= 6 {
            jumpTimes.removeAll()
            w.stopLoading()
            if w.canGoBack { w.goBack() } else { w.load(URLRequest(url: homeURL)) }
            toast("检测到无限跳转，已拦截")
        }
    }
    func webView(_ w: WKWebView, didFinish navigation: WKNavigation!) {
        if let u = w.url?.absoluteString, u.hasPrefix("http") {
            urlBar.text = u
            Store.addHistory(title: w.title ?? u, url: u)
        } else {
            urlBar.text = ""
        }
    }
    func webView(_ w: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        decisionHandler(.allow)
    }
    // 非用户手势的新窗口（自动弹窗）一律拦截
    func webView(_ w: WKWebView, createWebViewWith config: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil, navigationAction.navigationType == .linkActivated,
           let u = navigationAction.request.url {
            w.load(URLRequest(url: u))
        }
        return nil
    }
    func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "好", style: .default) { _ in completionHandler() })
        present(a, animated: true)
    }
    func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in completionHandler(false) })
        a.addAction(UIAlertAction(title: "确定", style: .default) { _ in completionHandler(true) })
        present(a, animated: true)
    }
}

extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}
