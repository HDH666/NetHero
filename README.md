# NetworkSpeedBar · Compact

[Download v1.2.0](https://github.com/HDH666/NetworkSpeedBar/releases/tag/v1.2.0) for Apple silicon and Intel Macs running macOS 13 or later. The ZIP contains an ad hoc signed app without Apple notarization. macOS may block it on first launch. Run `./build.sh --universal` to build both architectures locally.

[简体中文](README.zh.md)

A native AppKit menu bar app based on [eiis/NetworkSpeedBar v1.1.0](https://github.com/eiis/NetworkSpeedBar/tree/v1.1.0). The 34 pt item uses the macOS system font with monospaced digits. ↑ Upload appears above ↓ download. Arrows and units stay in fixed columns.

- Rates refresh every two seconds and show average bytes per second over the actual sample interval. Units scale automatically, with 1024 bytes per K.
- Click to view session upload and download totals, reset both counters or quit. Totals live in memory and clear on exit.
- Click 开机自启 to launch the app at login. A checkmark indicates that it is enabled. If approval is required, the app opens Login Items in System Settings.
- Rates show `–` at launch, after a reset or failed read, when no interfaces have comparable counters, or when successful samples are at least five seconds apart (including sleep). A valid interval with no traffic shows `0B`.

Upload and download are calculated independently. A counter rollback shows `–` only for the direction with no comparable interface. Other valid counters continue contributing to the totals.

## What counts

The app reads 64-bit byte counters on active, running interfaces named `en` followed by digits, including Wi-Fi and Ethernet. Totals include local traffic and the underlying VPN transport. The app skips separate `utun` counters. It neither inspects packet contents nor sends statistics anywhere.

Each interface has its own baseline. A failed read preserves the last good sample so the next successful read can recover bytes on continuing interfaces with intact counters. New interfaces start at their first reading. A disappearing interface or a counter rollback can leave the last interval uncounted.

## Build and test

On macOS 13 or later, install recent Xcode Command Line Tools and run the following commands.

```sh
git clone https://github.com/HDH666/NetworkSpeedBar.git
cd NetworkSpeedBar
./test.sh
open .build/NetworkSpeedBar.app
```

`./test.sh` checks project syntax, calls `./build.sh` to build and verify the local ad hoc signature, then tests sampling, formatting, rendering, menus and launch at login. A fake login service leaves system settings untouched. The script also checks stale resource removal and failed build recovery in a temporary directory. Run `./build.sh` alone to skip tests. You can also run the same Swift tests in Xcode with ⌘U. Both builds share version, bundle ID and deployment settings in `App.xcconfig`.

This fork has its own bundle ID. The upstream Homebrew cask and DMG install the original app.

[MIT license](LICENSE)
