# L 浏览器 iOS 版（iPhone / iPad）

黑白极简、苹果式连续圆角、无广告。与安卓版同名同风格，历史备份文件互通。

## 功能

- 浏览：底部地址栏药丸 + 黑色「前往」，顶部 ← → ↻ ⌂ ⬇ 无痕 ⋯
- 广告拦截：系统级 WKContentRuleList 规则，拦截常见广告域与自动弹窗
- 无痕模式：独立非持久数据池，不记历史
- 电脑模式：一键切换 Mac Safari UA
- 双指捏合缩放：系统原生支持
- 书签与历史：圆弧长条卡片、分类筛选（全部/网页/资讯/视频/小说）、收藏/删除
- 导出/导入：与安卓版「L历史备份.txt」互通，手机平板互搬
- 小说模式：提取正文、滑到底自动续下一章
- 提取视频：列出网页视频直链，MP4 直接下载（带进度、可终止）
- 独享模式：黑底只播放视频，网页其它内容一律不显示（M3U8 在 iOS 原生可播）
- 下载管理：每条显示保存位置「我的 iPhone/L/Downloads/文件名」，可打开、存到「文件」App、删除
- 防护：无限跳转拦截、返回劫持拦截、非手势弹窗拦截

## iOS 版如实说明（与安卓版的差异）

- M3U8 离线合并成 MP4：iOS 无离线转封装器，本版改为原生在线播放；MP4 直链可下载。
- 文档互转 / QQ音乐旧格式解密：本轮未移植到 iOS，安卓版已有。
- 腾讯 qlv / 爱奇艺 qsv / 优酷 kux 为服务端 DRM，任何平台离线都转不了（与安卓一致）。

## 安装（三选一）

### 路线 A：Windows 电脑 + Sideloadly（推荐，无需 Mac）
1. 电脑装 Sideloadly（sideloadly.io），iPhone 用数据线连电脑，信任此电脑。
2. 把 `L-unsigned.ipa`（本仓库 dist/ 目录或 Actions artifact）拖进 Sideloadly，填你的 Apple ID（免费账号即可）。
3. 点 Start 安装。iPhone 上：设置 → 通用 → VPN与设备管理 → 信任该开发者证书。
4. 免费账号签名 7 天有效，到期用 Sideloadly 重签一次即可（数据不丢）。

### 路线 B：AltStore
电脑装 AltServer，iPhone 装 AltStore，用 AltStore 打开 ipa 安装；同样 7 天重签（AltStore 可自动续）。

### 路线 C：有 Mac
Xcode 打开 `LBrowser.xcodeproj`，选自己的 Team，直接 Run 到手机；或 Product → Archive 导出 ipa。

## 云编译产出 IPA

仓库自带 `.github/workflows/ios.yml`：GitHub Actions 的 macOS runners 自动编译并把
`L-unsigned.ipa` 回传到 `dist/` 目录（同时上传 artifact）。公开仓库的 macOS 编译额度免费。

## 源码结构

- Sources/App.swift：入口、圆角 UI 工具、本地存储、广告规则
- Sources/Browser.swift：主浏览器、菜单、防护逻辑
- Sources/History.swift：书签与历史、导出/导入
- Sources/Novel.swift：小说模式
- Sources/Video.swift：提取视频、独享模式、下载管理
