import UIKit
import WebKit

// MARK: - 入口
@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window?.rootViewController = BrowserViewController()
        window?.makeKeyAndVisible()
        return true
    }
}

// MARK: - 黑白圆角 UI 工具（苹果式连续圆角）
enum UI {
    static func round(_ v: UIView, r: CGFloat, border: Bool = false) {
        v.layer.cornerRadius = r
        v.layer.cornerCurve = .continuous
        v.clipsToBounds = true
        if border {
            v.layer.borderWidth = 1
            v.layer.borderColor = UIColor.black.cgColor
        }
    }
    static func blackButton(_ title: String, size: CGFloat = 14) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(title, for: .normal)
        b.setTitleColor(.white, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: size, weight: .medium)
        b.backgroundColor = .black
        round(b, r: 18)
        return b
    }
    static func outlineButton(_ title: String, size: CGFloat = 14) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(title, for: .normal)
        b.setTitleColor(.black, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: size)
        b.backgroundColor = .white
        round(b, r: 18, border: true)
        return b
    }
    static func label(_ text: String, size: CGFloat, color: UIColor = .black,
                      weight: UIFont.Weight = .regular) -> UILabel {
        let l = UILabel()
        l.text = text
        l.font = .systemFont(ofSize: size, weight: weight)
        l.textColor = color
        l.numberOfLines = 0
        return l
    }
    static func card() -> UIView {
        let v = UIView()
        v.backgroundColor = .white
        round(v, r: 20, border: true)
        return v
    }
}

// MARK: - 本地存储：历史 / 书签（JSON，与安卓版同结构，可互导）
enum Store {
    static let defaults = UserDefaults.standard
    static func arr(_ key: String) -> [[String: Any]] {
        guard let s = defaults.string(forKey: key),
              let d = s.data(using: .utf8),
              let a = try? JSONSerialization.jsonObject(with: d) as? [[String: Any]] else { return [] }
        return a
    }
    static func save(_ key: String, _ a: [[String: Any]]) {
        if let d = try? JSONSerialization.data(withJSONObject: a),
           let s = String(data: d, encoding: .utf8) {
            defaults.set(s, forKey: key)
        }
    }
    static func addHistory(title: String, url: String) {
        guard url.hasPrefix("http") else { return }
        var a = arr("history")
        a.removeAll { ($0["u"] as? String) == url }
        a.append(["u": url, "t": title, "ts": Date().timeIntervalSince1970 * 1000])
        if a.count > 200 { a.removeFirst(a.count - 200) }
        save("history", a)
    }
    static func addBookmark(title: String, url: String) -> Bool {
        var a = arr("bookmarks")
        if a.contains(where: { ($0["u"] as? String) == url }) { return false }
        a.append(["u": url, "t": title, "ts": Date().timeIntervalSince1970 * 1000])
        if a.count > 100 { a.removeFirst(a.count - 100) }
        save("bookmarks", a)
        return true
    }
    static func downloadsDir() -> URL {
        let doc = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = doc.appendingPathComponent("Downloads", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }
    static func kindOf(_ name: String) -> String {
        let e = (name as NSString).pathExtension.lowercased()
        if ["mp4", "mov", "m4v", "avi", "mkv", "flv", "webm", "ts", "m3u8"].contains(e) { return "视频" }
        if ["zip", "rar", "7z", "tar", "gz"].contains(e) { return "压缩包" }
        if ["apk", "ipa", "exe"].contains(e) { return "安装包" }
        if ["doc", "docx", "xls", "xlsx", "ppt", "pptx", "pdf", "txt"].contains(e) { return "文档" }
        if ["mp3", "m4a", "flac", "wav", "ogg"].contains(e) { return "音频" }
        return "其他"
    }
}

// MARK: - 广告拦截（WKContentRuleList，系统级规则，无广告）
enum AdBlock {
    static let domains = ["doubleclick.net", "googlesyndication.com", "googleadservices.com",
        "adservice.google.com", "adnxs.com", "adsystem.com", "advertising.com",
        "scorecardresearch.com", "quantserve.com", "outbrain.com", "taboola.com",
        "criteo.com", "pubmatic.com", "rubiconproject.com", "openx.net",
        "cnzz.com", "umeng.com", "pos.baidu.com", "cb.baidu.com", "tanx.com",
        "alimama.com", "irs01.com", "mediav.com", "oadz.com"]
    static func install(_ config: WKWebViewConfiguration) {
        var rules: [[String: Any]] = []
        for d in domains {
            rules.append(["trigger": ["url-filter": ".*", "if-domain": ["*" + d]],
                          "action": ["type": "block"]])
        }
        rules.append(["trigger": ["url-filter": ".*", "resource-type": ["popup"]],
                      "action": ["type": "block"]])
        guard let data = try? JSONSerialization.data(withJSONObject: rules),
              let json = String(data: data, encoding: .utf8) else { return }
        // 抓住真正的 controller 实例：webView 初始化后再 add 也能生效
        let ucc = config.userContentController
        WKContentRuleListStore.default().compileContentRuleList(
            withIdentifier: "LAdBlock", encodedContentRuleList: json) { list, _ in
            if let list = list { ucc.add(list) }
        }
    }
}
