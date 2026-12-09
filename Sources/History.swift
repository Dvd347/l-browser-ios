import UIKit
import UniformTypeIdentifiers

// 关联对象键：全局固定地址（实例属性取地址是临时指针，会失效）
private let kURLKey = malloc(1)!

class HistoryViewController: UIViewController, UIDocumentPickerDelegate {
    var tab = 0          // 0 书签 1 历史
    var cat = "全部"
    let cats = ["全部", "网页", "资讯", "视频", "小说"]
    var list = UIScrollView()
    var content = UIView()
    var tabBtns: [UIButton] = []
    var catBtns: [UIButton] = []
    var heightC: NSLayoutConstraint?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        title = "书签与历史"
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "关闭", style: .plain, target: self, action: #selector(close))
        navigationItem.rightBarButtonItems = [
            UIBarButtonItem(title: "导入", style: .done, target: self, action: #selector(importData)),
            UIBarButtonItem(title: "导出", style: .plain, target: self, action: #selector(exportData))]
        build()
        reload()
    }
    @objc func close() { dismiss(animated: true) }

    func build() {
        let tabs = UIStackView()
        tabs.axis = .horizontal
        tabs.spacing = 8
        for (i, t) in ["书签", "历史"].enumerated() {
            let b = UI.blackButton(t)
            b.tag = i
            b.addAction(UIAction { [weak self] _ in self?.tab = i; self?.reload() }, for: .touchUpInside)
            tabs.addArrangedSubview(b)
            tabBtns.append(b)
        }
        let chipScroll = UIScrollView()
        chipScroll.showsHorizontalScrollIndicator = false
        let chips = UIStackView()
        chips.axis = .horizontal
        chips.spacing = 8
        for c in cats {
            let b = UI.outlineButton(c, size: 13)
            b.addAction(UIAction { [weak self] _ in self?.cat = c; self?.reload() }, for: .touchUpInside)
            b.heightAnchor.constraint(equalToConstant: 32).isActive = true
            b.widthAnchor.constraint(greaterThanOrEqualToConstant: 56).isActive = true
            chips.addArrangedSubview(b)
            catBtns.append(b)
        }
        chipScroll.addSubview(chips)
        chips.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            chips.topAnchor.constraint(equalTo: chipScroll.topAnchor),
            chips.bottomAnchor.constraint(equalTo: chipScroll.bottomAnchor),
            chips.leadingAnchor.constraint(equalTo: chipScroll.leadingAnchor),
            chips.trailingAnchor.constraint(equalTo: chipScroll.trailingAnchor),
            chips.heightAnchor.constraint(equalTo: chipScroll.heightAnchor)])
        list.addSubview(content)
        content.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: list.topAnchor),
            content.bottomAnchor.constraint(equalTo: list.bottomAnchor),
            content.leadingAnchor.constraint(equalTo: list.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: list.trailingAnchor),
            content.widthAnchor.constraint(equalTo: list.widthAnchor)])
        let stack = UIStackView(arrangedSubviews: [tabs, chipScroll, list])
        stack.axis = .vertical
        stack.spacing = 10
        view.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            stack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),
            tabs.heightAnchor.constraint(equalToConstant: 40),
            chipScroll.heightAnchor.constraint(equalToConstant: 36)])
    }

    func kindOf(_ u: String) -> String {
        let s = u.lowercased()
        if s.contains("video") || s.contains("v.qq") || s.contains("iqiyi") || s.contains("youku")
            || s.contains("bilibili") || s.contains(".mp4") || s.contains(".m3u8") { return "视频" }
        if s.contains("novel") || s.contains("book") || s.contains("biqu") || s.contains("shu")
            || s.contains("read") || s.contains("xiaoshuo") { return "小说" }
        if s.contains("news") || s.contains("toutiao") || s.contains("sina") || s.contains("163.com")
            || s.contains("sohu") || s.contains("ifeng") { return "资讯" }
        return "网页"
    }

    func reload() {
        for (i, b) in tabBtns.enumerated() {
            b.backgroundColor = i == tab ? .black : .white
            b.setTitleColor(i == tab ? .white : .black, for: .normal)
            UI.round(b, r: 18, border: i != tab)
        }
        for b in catBtns {
            let on = b.title(for: .normal) == cat
            b.backgroundColor = on ? .black : .white
            b.setTitleColor(on ? .white : .black, for: .normal)
            UI.round(b, r: 16, border: !on)
        }
        content.subviews.forEach { $0.removeFromSuperview() }
        let key = tab == 0 ? "bookmarks" : "history"
        var rows = Array(Store.arr(key).reversed())
        if cat != "全部" { rows = rows.filter { kindOf($0["u"] as? String ?? "") == cat } }
        var y: CGFloat = 4
        if rows.isEmpty {
            let l = UI.label("这里空空如也", size: 14, color: .gray)
            l.frame = CGRect(x: 0, y: 30, width: view.bounds.width - 24, height: 30)
            l.textAlignment = .center
            content.addSubview(l)
            y = 80
        }
        let df = DateFormatter()
        df.dateFormat = "MM-dd HH:mm"
        for r in rows {
            let u = r["u"] as? String ?? ""
            let t = r["t"] as? String ?? u
            let card = UIView()
            card.backgroundColor = .white
            UI.round(card, r: 20, border: true)
            let title = UI.label(t, size: 14, weight: .medium)
            title.numberOfLines = 1
            let sub = UI.label(u, size: 11, color: .gray)
            sub.numberOfLines = 1
            let ts = (r["ts"] as? Double) ?? 0
            let time = UI.label(ts > 0 ? df.string(from: Date(timeIntervalSince1970: ts / 1000)) : "", size: 10, color: .gray)
            let star = UI.outlineButton(tab == 0 ? "×" : "☆", size: 14)
            star.addAction(UIAction { [weak self] _ in
                guard let self = self else { return }
                if self.tab == 0 {
                    self.removeRow(key: key, url: u)
                } else {
                    let ok = Store.addBookmark(title: t, url: u)
                    self.alert(ok ? "已加入书签" : "已在书签中")
                }
            }, for: .touchUpInside)
            card.addSubview(title); card.addSubview(sub); card.addSubview(time); card.addSubview(star)
            for v in [title, sub, time, star] { v.translatesAutoresizingMaskIntoConstraints = false }
            NSLayoutConstraint.activate([
                card.leadingAnchor.constraint(equalTo: content.leadingAnchor),
                card.trailingAnchor.constraint(equalTo: content.trailingAnchor),
                card.topAnchor.constraint(equalTo: content.topAnchor, constant: y),
                card.heightAnchor.constraint(equalToConstant: 64),
                title.topAnchor.constraint(equalTo: card.topAnchor, constant: 10),
                title.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
                title.trailingAnchor.constraint(equalTo: star.leadingAnchor, constant: -8),
                sub.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 3),
                sub.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
                sub.trailingAnchor.constraint(equalTo: star.leadingAnchor, constant: -8),
                time.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -8),
                time.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
                star.centerYAnchor.constraint(equalTo: card.centerYAnchor),
                star.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -10),
                star.widthAnchor.constraint(equalToConstant: 34),
                star.heightAnchor.constraint(equalToConstant: 34)])
            content.addSubview(card)
            let tap = UITapGestureRecognizer(target: self, action: #selector(openRow(_:)))
            card.addGestureRecognizer(tap)
            card.isUserInteractionEnabled = true
            objc_setAssociatedObject(card, kURLKey, u, .OBJC_ASSOCIATION_RETAIN)
            y += 72
        }
        heightC?.isActive = false
        heightC = content.heightAnchor.constraint(greaterThanOrEqualToConstant: y + 8)
        heightC?.isActive = true
        list.contentSize = CGSize(width: 0, height: y + 8)
    }
    @objc func openRow(_ g: UITapGestureRecognizer) {
        guard let u = objc_getAssociatedObject(g.view, kURLKey) as? String,
              let url = URL(string: u) else { return }
        dismiss(animated: true) {
            if let b = UIApplication.shared.windows.first?.rootViewController as? BrowserViewController {
                b.webView.load(URLRequest(url: url))
            }
        }
    }
    func removeRow(key: String, url: String) {
        var a = Store.arr(key)
        a.removeAll { ($0["u"] as? String) == url }
        Store.save(key, a)
        reload()
    }

    // MARK: 导出 / 导入（与安卓版备份文件互通）
    @objc func exportData() {
        let all: [String: Any] = ["history": Store.arr("history"), "bookmarks": Store.arr("bookmarks")]
        guard let d = try? JSONSerialization.data(withJSONObject: all, options: .prettyPrinted) else { return }
        let f = FileManager.default.temporaryDirectory.appendingPathComponent("L历史备份.txt")
        try? d.write(to: f)
        let av = UIActivityViewController(activityItems: [f], applicationActivities: nil)
        present(av, animated: true)
    }
    @objc func importData() {
        let p = UIDocumentPickerViewController(forOpeningContentTypes: [.plainText, .text])
        p.delegate = self
        present(p, animated: true)
    }
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let u = urls.first, u.startAccessingSecurityScopedResource(),
              let d = try? Data(contentsOf: u),
              let obj = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else {
            alert("导入失败：请选择「L历史备份」文件"); return
        }
        u.stopAccessingSecurityScopedResource()
        let h = merge("history", obj["history"] as? [[String: Any]], cap: 200)
        let b = merge("bookmarks", obj["bookmarks"] as? [[String: Any]], cap: 100)
        reload()
        alert("导入完成：历史 +\(h) 条，书签 +\(b) 条")
    }
    func merge(_ key: String, _ incoming: [[String: Any]]?, cap: Int) -> Int {
        guard let incoming = incoming else { return 0 }
        var a = Store.arr(key)
        var seen = Set(a.compactMap { $0["u"] as? String })
        var added = 0
        for o in incoming {
            guard let u = o["u"] as? String, !u.isEmpty, !seen.contains(u) else { continue }
            seen.insert(u)
            var o = o
            if o["ts"] == nil { o["ts"] = Date().timeIntervalSince1970 * 1000 }
            a.append(o); added += 1
        }
        if a.count > cap { a.removeFirst(a.count - cap) }
        Store.save(key, a)
        return added
    }
    func alert(_ s: String) {
        let a = UIAlertController(title: nil, message: s, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "好", style: .default))
        present(a, animated: true)
    }
}
