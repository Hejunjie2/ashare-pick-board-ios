# 选股看板 · iPhone App（XuanGu）

把 <https://ashare-pick-board.app.workbuddy.host/?sharecode=URLHRBXAO4> 封装成可安装的 iPhone App。

## 特性

- 原生 SwiftUI 外壳 + WKWebView，联网时直接加载线上页面；断网或加载失败时自动回退到内置 HTML 快照（`XuanGu/Resources/board.html`），并显示「离线快照 · 点此重新连接」提示条。
- 在线页面与内置快照使用同一个 origin（`https://ashare-pick-board.app.workbuddy.host/`），本地记录（localStorage）互通，行情仍由页面自己向 `qt.gtimg.cn` 拉取。
- 竖屏、深色模式、启动图背景与页面底色一致（#0b1220）。
- 不含任何登录、埋点或第三方 SDK。

## 配置

- Bundle ID：`com.xiaoshui.xuangu`
- 最低系统：iOS 17.0
- 显示名：选股看板

## 构建

推送到 `main` 分支后，GitHub Actions（`.github/workflows/build.yml`）会在 macOS 上自动编译并把未签名的 `XuanGu-unsigned.ipa` 上传到 Releases 的 `latest`。

本地未在 Mac 上验证时可这样生成 Xcode 工程：安装 `xcodegen` 后执行 `xcodegen generate`。

## 更新内置快照

线上页面更新后，如需同步离线快照：把最新页面保存为 `XuanGu/Resources/board.html` 并推送即可。
