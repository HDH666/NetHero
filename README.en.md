<p align="center">
  <img src="docs/NetHero.png" width="160" alt="Bocchi with blue and yellow arrow hair clips">
</p>

<h1 align="center">NetHero</h1>

<p align="center">
  Guitar Hero plays the solo. NetHero watches the upload speed.<br>
  <a href="README.md">简体中文</a> · <a href="https://github.com/HDH666/NetHero/releases/latest">Download</a>
</p>

**NetHero is an open-source network speed monitor for the macOS menu bar.** Two rows show your live upload and download speeds. No Dock icon, no switching windows.

### 🎸 Guitar Hero, take 37

Finally nailed the solo. Edited the video. Hit upload. Stuck at 99%.

“M-maybe I should change the title… delete the description… maybe just delete the whole thing?”

One glance at the menu bar. **↑ 2.4M** and still ticking.

Okay. Hands off the mouse. One more run through the chorus.

### Follow the hair clips

Blue **↑ upload** on top, yellow **↓ download** below. The menu bar follows the same order. Speeds refresh every two seconds and units adjust automatically.

Click to see how much you’ve sent and received this session. Totals stay on your Mac and clear when you quit or click “重置统计”.

Enable “开机自启” and I’ll be there next time you log in. Please don’t tag me in the group chat…

### Take me home

Open the DMG and drag the app to Applications. Requires an Apple silicon Mac running macOS 13 or later.

### Project layout

Five Swift files run the show. The build, test and packaging scripts live in `scripts/`.

```text
NetHero/
├── NetHero/                          App sources
│   ├── AppDelegate.swift             Launch and create the menu controller
│   ├── StatusBarController.swift     Refresh timer, menu and launch at login
│   ├── NetworkTrafficMonitor.swift   Read counters, calculate rates and totals
│   ├── TrafficFormatter.swift        Choose units and shorten numbers
│   ├── SpeedRenderer.swift           Draw both rows, arrows and units
│   └── Resources/                    Compact app icon and Info.plist
├── Tests/                            Swift regression tests
├── NetHero.xcodeproj/                Xcode project and test scheme
├── App.xcconfig                      Version and system requirements
├── docs/                             Full-quality README artwork and AppIcon-original.icns
├── .github/workflows/                CI and release workflows
└── scripts/                          Build, test and packaging scripts
    ├── build.sh                      Build and sign the app
    ├── test.sh                       Regression, clean build and recovery checks
    ├── package-dmg.sh                Create the disk image
    └── dmg.py                        Set the Finder window layout
```

### Run it locally

Install Xcode Command Line Tools and run these commands from the project root.

```sh
./scripts/test.sh
open .build/NetHero.app
```

Run `./scripts/build.sh` to build without testing. With Python 3.13 installed, run `./scripts/package-dmg.sh` to create a disk image in `.build/release/`.

<sub>macOS may block the first launch because the app isn’t notarized by Apple. Based on <a href="https://github.com/eiis/NetworkSpeedBar">NetworkSpeedBar</a> · <a href="LICENSE">MIT license for code</a></sub>

<sub>Unofficial fan art inspired by Hitori Gotoh from <i>Bocchi the Rock!</i> This project is unaffiliated with the series.</sub>
