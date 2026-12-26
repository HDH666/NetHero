# NetworkSpeedBar 紧凑版

基于 [eiis/NetworkSpeedBar v1.1.0](https://github.com/eiis/NetworkSpeedBar/tree/v1.1.0) 修改。采用 macOS 系统字体，固定宽度为 34 点。上排 ↑ 显示上传，下排 ↓ 显示下载。

- 点击数字查看本次累计流量，也可以重置统计、打开偏好设置或退出。
- 刷新间隔可选 0.5、1 或 2 秒。菜单栏自动简写单位，1K 对应每秒 1024 字节。下拉菜单中的累计流量也自动换算单位。
- 如果系统没有空间显示按钮，请在系统菜单栏设置中腾出一个图标位。

应用按接口分别计算 Wi-Fi、有线等已启用的 en 编号接口的 64 位流量增量，包含局域网流量。不会另加 utun 等虚拟接口计数。新接口首次出现时建立基线，计数重置不会抵消其他接口的流量。

## 本地构建

需要 macOS 13 或更新版本以及新版 Xcode 命令行工具。也可用 Xcode 打开项目。

```sh
git clone https://github.com/HDH666/NetworkSpeedBar.git
cd NetworkSpeedBar
./test.sh
./build.sh
open .build/NetworkSpeedBar.app
```

命令行构建使用本地临时签名。此版本独立保存偏好设置。原项目的 Homebrew 安装命令和发布包仍指向上游版本。仓库中的原始技术文档与任务列表仅供参考。

[MIT 许可证](LICENSE)
