# NetworkSpeedBar · Compact

[简体中文](README.zh.md)

A compact macOS menu bar network monitor based on [eiis/NetworkSpeedBar v1.1.0](https://github.com/eiis/NetworkSpeedBar/tree/v1.1.0). The 34-point status item uses the macOS system font and always shows ↑ upload above ↓ download.

The AppKit app samples every two seconds. Click the rates to see session totals, reset the counters or quit. Session totals scale automatically. The compact title always uses abbreviated automatic units, with 1024 bytes per K.

The app samples 64-bit counters on active en-numbered interfaces, including Wi-Fi and Ethernet. It includes local traffic and skips separate tunnel counts. It does not measure your line capacity. Each interface establishes its own baseline. Disconnected interfaces and counter resets do not subtract traffic from other interfaces.

## Build on a Mac

Use macOS 13 or later with current Xcode Command Line Tools, or open the included Xcode project. The command-line build uses a local ad hoc signature.

```sh
git clone https://github.com/HDH666/NetworkSpeedBar.git
cd NetworkSpeedBar
./test.sh
./build.sh
open .build/NetworkSpeedBar.app
```

This fork has its own bundle ID. The upstream Homebrew cask and DMG install the upstream version. The original design notes and task list are preserved for historical context.

[MIT license](LICENSE)
