<p align="center">
  <img src="docs/NetHero.png" width="160" alt="波奇酱戴着蓝色上箭头和黄色下箭头发夹">
</p>

<h1 align="center">NetHero</h1>

<p align="center">
  Guitar Hero 负责弹，NetHero 负责盯着上传速度。<br>
  <a href="README.en.md">English</a> · <a href="https://github.com/HDH666/NetHero/releases/latest">下载最新版</a>
</p>

**NetHero 是一款开源的 macOS 菜单栏网速监控工具。** 两行数字，抬眼就能看见实时上传和下载速度。不占 Dock，也不用切出正在看的窗口。

### 🎸 Guitar Hero 的第 37 次重录

最后那段 Solo 终于一遍过了。剪好视频，点下上传，进度条停在了 99%。

「要、要不趁现在把标题改一下……顺便把简介删了……干脆别发了吧……」

抬头一看，菜单栏里的 **↑ 2.4M** 还在跳。

好，手离开鼠标。再练一遍副歌。

### 看发夹就知道啦

蓝色发夹 **↑ 上传**，黄色发夹 **↓ 下载**。菜单栏里也是上排上传、下排下载，每两秒刷新一次，单位自动换。

点一下网速，就能看到这次一共传了多少、收了多少。统计只留在 Mac 上，退出或点「重置统计」就清零。

勾上「开机自启」，下次登录我就自己来。……不用在群里艾特我。

### 带我回家

打开 DMG，把 NetHero 拖进「应用程序」。需要 Apple 芯片 Mac 和 macOS 13 或更高版本。

### 幕后分工 · 项目结构

台前只有两行数字，幕后有 5 个 Swift 文件。构建、测试和打包的脚本都在 `scripts/` 里。

```text
NetHero/
├── NetHero/                          应用源码
│   ├── AppDelegate.swift             启动应用，创建菜单栏控制器
│   ├── StatusBarController.swift     定时刷新、下拉菜单和开机自启
│   ├── NetworkTrafficMonitor.swift   读取网卡数据，计算速度和累计流量
│   ├── TrafficFormatter.swift        选择单位，缩短数字
│   ├── SpeedRenderer.swift           绘制两行数字、箭头和单位
│   └── Resources/                    压缩版应用图标和配置信息
├── Tests/                            Swift 回归测试
├── NetHero.xcodeproj/                Xcode 工程和测试方案
├── App.xcconfig                      版本号和系统要求
├── docs/                             高清 README 插图和原版 AppIcon-original.icns
├── .github/workflows/                自动测试和发布打包
└── scripts/                          构建、测试和打包
    ├── build.sh                      编译和签名
    ├── test.sh                       运行回归测试，检查干净构建和失败恢复
    ├── package-dmg.sh                制作安装镜像
    └── dmg.py                        设置 DMG 安装窗口布局
```

### 在自己的 Mac 上跑起来

装好 Xcode 命令行工具，在项目根目录运行这两行。

```sh
./scripts/test.sh
open .build/NetHero.app
```

只想构建可以运行 `./scripts/build.sh`。制作 DMG 还需要 Python 3.13，运行 `./scripts/package-dmg.sh` 后，安装包会出现在 `.build/release/`。

<sub>应用未经 Apple 公证，首次打开时可能被系统拦截。基于 <a href="https://github.com/eiis/NetworkSpeedBar">NetworkSpeedBar</a> 改编 · <a href="LICENSE">代码采用 MIT 许可</a></sub>

<sub>图标是以《孤独摇滚！》后藤一里为灵感的同人创作，项目与原作官方无关。</sub>
