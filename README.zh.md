# NetworkSpeedBar 紧凑版

基于 [eiis/NetworkSpeedBar v1.1.0](https://github.com/eiis/NetworkSpeedBar/tree/v1.1.0) 修改。默认使用一个系统方形菜单栏按钮，采用 macOS 系统字体。上排显示上传，下排显示下载。数值变化时保持固定宽度，默认隐藏箭头和每秒后缀。

- 点击数字查看完整速率和本次累计流量，也可以重置统计、打开偏好设置或退出。
- 需要方向提示时可勾选“显示方向箭头”，按钮随之加宽至 34 点。
- 刷新间隔可选 0.5、1 或 2 秒。菜单栏自动简写单位，1K 对应每秒 1024 字节。偏好设置里的单位选项控制下拉菜单中的详细速率。
- 如果系统没有空间显示按钮，再次打开应用可调出偏好设置，关闭方向箭头。若仍不可见，请在系统菜单栏设置中腾出一个图标位。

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
