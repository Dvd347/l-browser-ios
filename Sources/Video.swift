import UIKit
import WebKit
import AVKit
import UniformTypeIdentifiers

// MARK: - 提取视频：列出网页内视频直链，MP4 直接下载；M3U8 在 iOS 可原生播放
class VideoViewController: UIViewController, URLSessionDownloadDelegate {
    weak var source: WKWebView?
    var rows: [[String: String]] = []
    var list = UIScrollView()
    var content = UIView()
    var session: URLSession!
    var task: URLSessionDownloadTask?
    var progressLabel = UI.label("", size: 12, color: .gray)
    var cancelBtn = UI.outlineButton("终止下载", size: 13)
    var destName = ""
    var heightC: NSLayoutConstraint?

    init(source: WKWebView) { self.source = source; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        title = "提取视频"
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "关闭", style: .plain, target: self, action: #selector(close))
        session = URLSession(configuration: .default, delegate: self, delegateQueue: .main)
        list.addSubview(content)
        view.addSubview(list)
        list.translatesAutoresizingMaskIntoConstraints = false
        content.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            list.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            list.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            list.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            list.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            content.topAnchor.constraint(equalTo: list.topAnchor),
            content.bottomAnchor.constraint(equalTo: list.bottomAnchor),
            content.leadingAnchor.constraint(equalTo: list.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: list.trailingAnchor),
            content.widthAnchor.constraint(equalTo: list.widthAnchor)])
        cancelBtn.isHidden = true
        cancelBtn.addAction(UIAction { [weak self] _ in
            self?.task?.cancel()
            self?.progressLabel.text = "已终止，半成品已清理"
            self?.cancelBtn.isHidden = true
        }, for: .touchUpInside)
        extract()
    }
    @objc func close() { task?.cancel(); dismiss(animated: true) }

    static let videoJS = """
    (function(){
      function dec(s){var t=document.createElement('textarea');t.innerHTML=s;return t.value;}
      var out=[],seen={};
      function add(u,kind){u=dec(u);if(!u||/^blob:|^data:|^javascript/.test(u))return;
        if(seen[u])return;seen[u]=1;out.push({u:u,k:kind});}
      var vs=document.querySelectorAll('video,source');
      for(var i=0;i<vs.length;i++){var s=vs[i].src||vs[i].getAttribute('src');
        if(s)add(s,/\\.m3u8(\\?|$)/i.test(s)?'hls':'video');}
      var html=document.documentElement.innerHTML;
      var re=/https?:\\/\\/[^\\s"'<>\\\\]+?\\.(m3u8|mp4|flv|webm|mov|m4v|ts)(\\?[^\\s"'<>\\\\]*)?/gi,m;
      while((m=re.exec(html))){add(m[0],m[1].toLowerCase()==='m3u8'?'hls':'video');}
      return JSON.stringify(out.slice(0,40));
    })();
    """
    func extract() {
        source?.evaluateJavaScript(Self.videoJS) { [weak self] res, _ in
            guard let self = self, let s = res as? String,
                  let d = s.data(using: .utf8),
                  let a = try? JSONSerialization.jsonObject(with: d) as? [[String: String]] else {
                self?.render(); return
            }
            self.rows = a
            self.render()
        }
    }
    func render() {
        content.subviews.forEach { $0.removeFromSuperview() }
        var y: CGFloat = 8
        let head = UI.label(rows.isEmpty ? "没提取到视频直链（加密播放的站点提取不到）" : "共 \(rows.count) 条 · 点「下载」存到本机", size: 13, color: .gray)
        head.frame = CGRect(x: 14, y: y, width: view.bounds.width - 28, height: 20)
        content.addSubview(head); y += 28
        content.addSubview(progressLabel)
        progressLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            progressLabel.topAnchor.constraint(equalTo: content.topAnchor, constant: y),
            progressLabel.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 14)])
        y += 22
        cancelBtn.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(cancelBtn)
        NSLayoutConstraint.activate([
            cancelBtn.topAnchor.constraint(equalTo: content.topAnchor, constant: y),
            cancelBtn.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 14),
            cancelBtn.heightAnchor.constraint(equalToConstant: 32)])
        y += 40
        for r in rows {
            let u = r["u"] ?? ""
            let kind = r["k"] ?? "video"
            let card = UIView(); card.backgroundColor = .white
            UI.round(card, r: 20, border: true)
            let name = UI.label((u as NSString).lastPathComponent.components(separatedBy: "?")[0], size: 13, weight: .medium)
            name.numberOfLines = 1
            let tag = UI.label(kind == "hls" ? "M3U8 流" : "视频直链", size: 11, color: .gray)
            let act = UI.blackButton(kind == "hls" ? "播放" : "下载", size: 13)
            act.addAction(UIAction { [weak self] _ in
                if kind == "hls" { self?.play(u) } else { self?.download(u) }
            }, for: .touchUpInside)
            card.addSubview(name); card.addSubview(tag); card.addSubview(act)
            for v in [name, tag, act] { v.translatesAutoresizingMaskIntoConstraints = false }
            NSLayoutConstraint.activate([
                card.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 12),
                card.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -12),
                card.topAnchor.constraint(equalTo: content.topAnchor, constant: y),
                card.heightAnchor.constraint(equalToConstant: 62),
                name.topAnchor.constraint(equalTo: card.topAnchor, constant: 10),
                name.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
                name.trailingAnchor.constraint(equalTo: act.leadingAnchor, constant: -8),
                tag.topAnchor.constraint(equalTo: name.bottomAnchor, constant: 3),
                tag.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
                act.centerYAnchor.constraint(equalTo: card.centerYAnchor),
                act.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -10),
                act.widthAnchor.constraint(equalToConstant: 56),
                act.heightAnchor.constraint(equalToConstant: 34)])
            content.addSubview(card)
            y += 70
        }
        heightC?.isActive = false
        heightC = content.heightAnchor.constraint(greaterThanOrEqualToConstant: y + 10)
        heightC?.isActive = true
        list.contentSize = CGSize(width: 0, height: y + 10)
    }
    func play(_ u: String) {
        guard let url = URL(string: u) else { return }
        let p = AVPlayerViewController()
        p.player = AVPlayer(url: url)
        present(p, animated: true) { p.player?.play() }
    }
    func download(_ u: String) {
        guard let url = URL(string: u) else { return }
        task?.cancel()
        var n = (u as NSString).lastPathComponent.components(separatedBy: "?")[0]
        if n.isEmpty || !n.contains(".") { n = "video_\(Int(Date().timeIntervalSince1970)).mp4" }
        destName = n
        progressLabel.text = "正在下载 \(n) …"
        cancelBtn.isHidden = false
        task = session.downloadTask(with: url)
        task?.resume()
    }
    func urlSession(_ s: URLSession, downloadTask: URLSessionDownloadTask,
                    didFinishDownloadingTo location: URL) {
        let dest = Store.downloadsDir().appendingPathComponent(destName)
        try? FileManager.default.removeItem(at: dest)
        do {
            try FileManager.default.moveItem(at: location, to: dest)
            progressLabel.text = "已下载：\(destName)（下载管理里可看位置）"
        } catch {
            progressLabel.text = "保存失败：\(error.localizedDescription)"
        }
        cancelBtn.isHidden = true
    }
    func urlSession(_ s: URLSession, downloadTask: URLSessionDownloadTask,
                    didWriteData bytesWritten: Int64, totalBytesWritten: Int64,
                    totalBytesExpectedToWrite: Int64) {
        if totalBytesExpectedToWrite > 0 {
            let p = Int(Double(totalBytesWritten) / Double(totalBytesExpectedToWrite) * 100)
            progressLabel.text = "正在下载 \(destName) … \(p)%"
        }
    }
    func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let e = error as NSError?, e.code != NSURLErrorCancelled {
            progressLabel.text = "下载失败：\(e.localizedDescription)"
            cancelBtn.isHidden = true
        }
    }
}

// MARK: - 独享模式：黑底只放视频，网页其它内容一律不显示
class WatchViewController: UIViewController {
    weak var source: WKWebView?
    init(source: WKWebView) { self.source = source; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError() }
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        title = "独享模式"
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "关闭", style: .plain, target: self, action: #selector(close))
        source?.evaluateJavaScript(VideoViewController.videoJS) { [weak self] res, _ in
            guard let self = self, let s = res as? String,
                  let d = s.data(using: .utf8),
                  let a = try? JSONSerialization.jsonObject(with: d) as? [[String: String]],
                  let first = a.first, let u = first["u"], let url = URL(string: u) else {
                let l = UI.label("这个页面没有可播放的视频", size: 14, color: .white)
                l.textAlignment = .center
                l.frame = self.view.bounds
                self.view.addSubview(l)
                return
            }
            let p = AVPlayerViewController()
            p.player = AVPlayer(url: url)
            p.view.frame = self.view.bounds
            self.addChild(p)
            self.view.addSubview(p.view)
            p.didMove(toParent: self)
            p.player?.play()
        }
    }
    @objc func close() { dismiss(animated: true) }
}

// MARK: - 下载管理：每条显示保存位置，可打开 / 存到「文件」/ 删除
class DownloadsViewController: UIViewController, UIDocumentPickerDelegate {
    var list = UIScrollView()
    var content = UIView()
    var pendingExport: URL?
    var heightC: NSLayoutConstraint?
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        title = "下载管理"
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "关闭", style: .plain, target: self, action: #selector(close))
        list.addSubview(content)
        view.addSubview(list)
        list.translatesAutoresizingMaskIntoConstraints = false
        content.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            list.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            list.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            list.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            list.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            content.topAnchor.constraint(equalTo: list.topAnchor),
            content.bottomAnchor.constraint(equalTo: list.bottomAnchor),
            content.leadingAnchor.constraint(equalTo: list.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: list.trailingAnchor),
            content.widthAnchor.constraint(equalTo: list.widthAnchor)])
        reload()
    }
    @objc func close() { dismiss(animated: true) }
    func reload() {
        content.subviews.forEach { $0.removeFromSuperview() }
        let dir = Store.downloadsDir()
        let files = ((try? FileManager.default.contentsOfDirectory(at: dir,
            includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey])) ?? [])
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
        var y: CGFloat = 8
        let head = UI.label(files.isEmpty ? "还没有下载过文件" : "共 \(files.count) 个文件 · 位置：我的 iPhone/L/Downloads", size: 12, color: .gray)
        head.frame = CGRect(x: 14, y: y, width: view.bounds.width - 28, height: 20)
        content.addSubview(head); y += 28
        for f in files {
            let card = UIView(); card.backgroundColor = .white
            UI.round(card, r: 20, border: true)
            let name = UI.label(f.lastPathComponent, size: 13, weight: .medium)
            name.numberOfLines = 1
            let size = (try? f.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            let path = UI.label("我的 iPhone/L/Downloads/\(f.lastPathComponent) · \(size / 1024) KB", size: 10, color: .gray)
            path.numberOfLines = 1
            let open = UI.outlineButton("打开", size: 12)
            open.addAction(UIAction { [weak self] _ in
                let av = UIActivityViewController(activityItems: [f], applicationActivities: nil)
                self?.present(av, animated: true)
            }, for: .touchUpInside)
            let save = UI.outlineButton("存文件", size: 12)
            save.addAction(UIAction { [weak self] _ in
                let p = UIDocumentPickerViewController(forExporting: [f])
                p.delegate = self
                self?.present(p, animated: true)
            }, for: .touchUpInside)
            let del = UI.outlineButton("×", size: 14)
            del.addAction(UIAction { [weak self] _ in
                try? FileManager.default.removeItem(at: f)
                self?.reload()
            }, for: .touchUpInside)
            card.addSubview(name); card.addSubview(path)
            card.addSubview(open); card.addSubview(save); card.addSubview(del)
            for v in [name, path, open, save, del] { v.translatesAutoresizingMaskIntoConstraints = false }
            NSLayoutConstraint.activate([
                card.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 12),
                card.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -12),
                card.topAnchor.constraint(equalTo: content.topAnchor, constant: y),
                card.heightAnchor.constraint(equalToConstant: 78),
                name.topAnchor.constraint(equalTo: card.topAnchor, constant: 10),
                name.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
                name.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
                path.topAnchor.constraint(equalTo: name.bottomAnchor, constant: 3),
                path.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
                path.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
                del.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -8),
                del.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -10),
                del.widthAnchor.constraint(equalToConstant: 32),
                del.heightAnchor.constraint(equalToConstant: 28),
                save.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -8),
                save.trailingAnchor.constraint(equalTo: del.leadingAnchor, constant: -6),
                save.widthAnchor.constraint(equalToConstant: 56),
                save.heightAnchor.constraint(equalToConstant: 28),
                open.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -8),
                open.trailingAnchor.constraint(equalTo: save.leadingAnchor, constant: -6),
                open.widthAnchor.constraint(equalToConstant: 44),
                open.heightAnchor.constraint(equalToConstant: 28)])
            content.addSubview(card)
            y += 86
        }
        heightC?.isActive = false
        heightC = content.heightAnchor.constraint(greaterThanOrEqualToConstant: y + 10)
        heightC?.isActive = true
        list.contentSize = CGSize(width: 0, height: y + 10)
    }
}
