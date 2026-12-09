import UIKit
import WebKit

// 小说模式：提取正文，滑到底自动加载下一章拼接，不用点「下一章」
class NovelViewController: UIViewController, WKNavigationDelegate {
    let startURL: URL
    var loader: WKWebView!
    var scroll = UIScrollView()
    var text = UILabel()
    var status = UI.label("", size: 12, color: .gray)
    var loading = false
    var chapters = 0
    var token = 0
    var nextURL: URL?

    init(url: URL) { startURL = url; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        title = "小说模式"
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "关闭", style: .plain, target: self, action: #selector(close))
        text.numberOfLines = 0
        text.font = .systemFont(ofSize: 17)
        text.textColor = .black
        scroll.addSubview(text)
        scroll.addSubview(status)
        view.addSubview(scroll)
        scroll.translatesAutoresizingMaskIntoConstraints = false
        text.translatesAutoresizingMaskIntoConstraints = false
        status.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            text.topAnchor.constraint(equalTo: scroll.topAnchor, constant: 16),
            text.leadingAnchor.constraint(equalTo: scroll.leadingAnchor, constant: 20),
            text.trailingAnchor.constraint(equalTo: scroll.trailingAnchor, constant: -20),
            text.widthAnchor.constraint(equalTo: scroll.widthAnchor, constant: -40),
            status.topAnchor.constraint(equalTo: text.bottomAnchor, constant: 14),
            status.centerXAnchor.constraint(equalTo: scroll.centerXAnchor),
            status.bottomAnchor.constraint(equalTo: scroll.bottomAnchor, constant: -20)])
        scroll.delegate = self
        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .default()
        loader = WKWebView(frame: CGRect(x: 0, y: 0, width: 1, height: 1), configuration: cfg)
        loader.navigationDelegate = self
        loader.isHidden = true
        view.addSubview(loader)   // 必须挂进视图树，否则部分内核不触发回调
        loadChapter(startURL, retry: 0)
    }
    @objc func close() { dismiss(animated: true) }

    static let extractJS = """
    (function(){
      function txt(el){ return (el.innerText || el.textContent || '').replace(/\\n{3,}/g,'\\n\\n').trim(); }
      var sels=['#content','#chaptercontent','.content','#booktext','.booktext','#htmlContent',
                '.read-content','#chapterContent','.chapter-content','article','.novel-content','#novelcontent'];
      var best=null,bl=0;
      for(var i=0;i<sels.length;i++){var e=document.querySelector(sels[i]);
        if(e){var t=txt(e); if(t.length>bl){bl=t.length;best=t;}}}
      if(!best||bl<200){
        var ds=document.querySelectorAll('div,section');
        for(var j=0;j<ds.length;j++){var t2=txt(ds[j]);
          if(t2.length>bl&&t2.length<60000){bl=t2.length;best=t2;}}
      }
      var next=null;
      var as=document.querySelectorAll('a');
      for(var k=0;k<as.length;k++){var s2=(as[k].innerText||as[k].textContent||'').trim();
        if(/^(下一章|下一页|下一节|继续阅读|下一章\\s*>>?|>>)$/.test(s2)||s2.indexOf('下一章')===0){
          var h=as[k].getAttribute('href');
          if(h&&!/^javascript|^#/.test(h)){next=as[k].href;break;}}}
      return JSON.stringify({t:best||'',n:next||'',title:document.title});
    })();
    """

    func loadChapter(_ url: URL, retry: Int) {
        loading = true
        token += 1
        let my = token
        status.text = "正在加载第 \(chapters + 1) 章…"
        nextURL = nil
        loader.load(URLRequest(url: url))
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in
            guard let self = self, self.token == my, self.loading else { return }
            self.extract(my: my, url: url, retry: retry)   // 兜底强制提取
        }
    }
    func webView(_ w: WKWebView, didFinish navigation: WKNavigation!) {
        let my = token
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            self?.extract(my: my, url: w.url ?? self?.startURL ?? URL(string: "about:blank")!, retry: 0)
        }
    }
    func extract(my: Int, url: URL, retry: Int) {
        guard my == token, loading else { return }
        loader.evaluateJavaScript(Self.extractJS) { [weak self] res, _ in
            guard let self = self, my == self.token else { return }
            guard let s = res as? String,
                  let d = s.data(using: .utf8),
                  let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
                  let body = o["t"] as? String, body.count > 100 else {
                if retry < 3 {
                    self.loader.reload()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        self.extract(my: my, url: url, retry: retry + 1)
                    }
                } else {
                    self.loading = false
                    self.status.text = "这一页提取不到正文，换个小说页试试"
                }
                return
            }
            self.loading = false
            self.chapters += 1
            let title = (o["title"] as? String) ?? ""
            let piece = (title.isEmpty ? "" : "\n\n【\(title)】\n\n") + body
            self.text.text = (self.text.text ?? "") + piece
            if let n = o["n"] as? String, let nu = URL(string: n) {
                self.nextURL = nu
                self.status.text = "已读 \(self.chapters) 章 · 滑到底自动续下一章"
            } else {
                self.nextURL = nil
                self.status.text = "已读 \(self.chapters) 章 · 已是最后一页"
            }
            self.view.setNeedsLayout()
        }
    }
}

extension NovelViewController: UIScrollViewDelegate {
    func scrollViewDidScroll(_ sv: UIScrollView) {
        guard !loading, let n = nextURL else { return }
        if sv.contentOffset.y + sv.bounds.height > sv.contentSize.height - 300 {
            loadChapter(n, retry: 0)
        }
    }
}
