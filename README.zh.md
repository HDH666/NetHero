# NetworkSpeedBar · 紧凑版

[下载 v1.2.0](https://github.com/HDH666/NetworkSpeedBar/releases/tag/v1.2.0)，仅支持运行 macOS 13 或更高版本的 Apple 芯片 Mac（arm64）。应用使用临时签名，未经 Apple 公证，首次启动时可能被系统拦截。

[English](README.md)

基于 [eiis/NetworkSpeedBar v1.1.0](https://github.com/eiis/NetworkSpeedBar/tree/v1.1.0) 的原生 AppKit 菜单栏应用。占用 34 pt，使用 macOS 系统字体和等宽数字。上排 ↑ 上传，下排 ↓ 下载，箭头和单位的位置固定。

- 每两秒刷新一次，按实际采样间隔计算平均字节速率。单位自动缩写，1 K = 1024 字节。
- 点击可查看本次上传和下载总量、重置统计或退出。总量只保存在内存中，退出即清零。
- 点击「开机自启」可切换登录时自动启动。前面的 ✓ 表示已开启。若需要授权，会打开系统设置中的登录项页面。
- 启动、重置、读取失败、没有可比较的网卡读数，或两次成功采样间隔达到 5 秒（含睡眠时间）时，速率显示为 `–`。有效采样期间没有流量时显示 `0B`。

上传和下载独立计算。计数器回退时，只有缺少可比读数的方向显示 `–`，其余有效流量继续累计。

## 统计范围

读取处于启用和运行状态的 `en数字` 接口（如 Wi-Fi 和以太网）的 64 位字节计数器。包含局域网流量，VPN 的底层传输会计入，不再叠加 `utun` 隧道。应用不读取数据包内容，也不上传统计数据。

每个接口单独计算增量。读取失败时保留上一次成功的基线，恢复后可补计持续存在且计数正常的接口流量。新接口从首次读数开始统计。接口消失或计数器回退时，最后一段流量可能漏计。

## 构建与测试

在运行 macOS 13 或更高版本的 Apple 芯片 Mac 上安装新版 Xcode 命令行工具，然后执行以下命令。

```sh
git clone https://github.com/HDH666/NetworkSpeedBar.git
cd NetworkSpeedBar
./scripts/test.sh
open .build/NetworkSpeedBar.app
```

`./scripts/test.sh` 检查工程文件语法、调用 `./scripts/build.sh` 构建并验证本机临时签名，再测试采样、格式化、绘制、菜单和自启逻辑。自启测试使用模拟服务，不会修改登录项。脚本还在临时目录验证旧资源清理和构建失败时保留原应用的行为。仅构建时运行 `./scripts/build.sh`。也可以用 Xcode 打开工程，按 ⌘U 运行同一组 Swift 测试。两种构建方式共用 `App.xcconfig` 中的版本、标识符和部署设置。

本分支使用独立的应用标识符。上游的 Homebrew cask 和 DMG 安装的是原版。

[MIT 许可证](LICENSE)

## 制作 DMG

在装有 Python 3.13 和 Xcode 命令行工具的 Apple 芯片 Mac 上运行 `./scripts/package-dmg.sh`，或运行 `./scripts/package-dmg.sh 路径/安装包.zip` 复用已签名的应用。脚本在 `.build/` 中创建独立的 Python 环境，将 DMG 和 SHA-256 校验文件写入 `.build/release/`。打开镜像后，将应用拖入「应用程序」文件夹。

发布与 `App.xcconfig` 版本对应的 GitHub Release（标签格式为 `v主版本.次版本.修订号`）时，GitHub Actions 自动补充 DMG。工作流优先使用该版本的 arm64 ZIP，缺少 ZIP 时从标签构建，已有 DMG 时跳过。
