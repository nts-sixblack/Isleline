<p align="center">
  <img src="Release/site/assets/icon.png" width="112" height="112" alt="Isleline app icon">
</p>

<h1 align="center">Isleline</h1>

<p align="center">Battery, audio, focus timers, and a file shelf at the top of your Mac.</p>

<p align="center">
  <a href="https://github.com/nts-sixblack/Isleline/releases/latest"><strong>Download for macOS</strong></a> ·
  <a href="docs/INSTALL.md">Installation</a> ·
  <a href="docs/USAGE.md">User guide</a> ·
  <a href="README.vi.md" lang="vi">Tiếng Việt</a>
</p>

<p align="center">
  <a href="https://github.com/nts-sixblack/Isleline/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/nts-sixblack/Isleline/actions/workflows/ci.yml/badge.svg"></a>
  <img alt="macOS 14 or later" src="https://img.shields.io/badge/macOS-14%2B-blue">
  <img alt="Apple silicon and Intel" src="https://img.shields.io/badge/Universal-Apple%20silicon%20%2B%20Intel-blue">
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/license-MIT-green"></a>
</p>

![Isleline's expanded island above the Today dashboard, with battery and audio output controls](Release/site/assets/01-today.webp)

Isleline is an open-source macOS utility that fits around the camera notch. On a display without a notch, it appears just below the menu bar. Click the island for quick controls, or open the dashboard for a larger view. The interface is available in English and Vietnamese.

## Features

| Feature | What you can do |
| --- | --- |
| **Today** | See the date, time, battery and power source. Adjust or mute sound when your current audio device supports it. |
| **Audio** | Add local audio files, seek, pause and skip tracks. Optionally show Spotify or YouTube titles and play or pause from the island. |
| **Focus** | Start a focus or break timer, keep a quick note, and enable optional notifications. A running timer keeps its deadline while your Mac sleeps. |
| **Shelf** | Drop files from Finder, open an imported copy, or drag or save a copy to another location. |
| **Settings** | Pick a display, expand on hover, show the island in full screen, choose which activity appears, and open Isleline at login. |

### Screenshots

| Audio | Focus | Shelf |
| --- | --- | --- |
| ![Audio library and playback controls](Release/site/assets/02-audio.webp) | ![Focus timer and quick note](Release/site/assets/03-focus.webp) | ![File Shelf with example imports](Release/site/assets/04-shelf.webp) |

[Full-size screenshots](Release/Screenshots/) · [Product and design](PRODUCT.md) · [Design system](DESIGN.md)

## Install and get started

1. Download the DMG from [GitHub Releases](https://github.com/nts-sixblack/Isleline/releases/latest). The Universal build runs on macOS 14 or later on Apple silicon and Intel. Xcode is only needed to build from source.
2. Open the DMG and drag **Isleline** to **Applications**. The GitHub build is signed ad hoc and has no Apple notarization. Follow the [installation guide](docs/INSTALL.md) to verify the download and open the app if macOS asks for approval.
3. Open Isleline. The dashboard opens on first launch. Use the island’s **…** menu for the dashboard, Settings and Quit.

For Spotify desktop or YouTube in Chrome or Safari, connect the source in **Settings → Spotify and YouTube**. Each source requires macOS Automation permission. See the [media setup and troubleshooting guide](docs/USAGE.md#spotify-and-youtube) for the browser settings.

## Privacy

Isleline keeps imported files, notes, timer state and settings on your Mac. It uses App Sandbox and has no account, ads, analytics or in-app purchases. Spotify and YouTube connections are optional and use local Apple Events. [Privacy policy](docs/PRIVACY.md)

## Build from source

Install **Xcode 26.2 or later**, then open the shared Isleline scheme and press **⌘R**.

```sh
git clone https://github.com/nts-sixblack/Isleline.git
cd Isleline
open Isleline.xcodeproj
```

Run `Scripts/check.sh` for the domain, file storage, playback script and configuration checks. Run `Scripts/build-release.sh` to produce the Universal DMG, ZIP and checksums in `Build/dist/`. [Build and contribution guide](CONTRIBUTING.md)

## Project layout

| Path | Contents |
| --- | --- |
| [Isleline/](Isleline/) | AppKit island and dashboard windows, SwiftUI views, audio, power, timer and file storage |
| [Config/](Config/) | Xcode build settings, app metadata, sandbox entitlements and publisher overrides |
| [Scripts/](Scripts/) and [Tests/](Tests/) | Build, packaging and local checks |
| [docs/](docs/) and [Release/](Release/) | User guides, install insert, support site, screenshots and App Store materials |

## Support and contributing

[Search or report an issue](https://github.com/nts-sixblack/Isleline/issues) · [Contribute](CONTRIBUTING.md) · [Release history](CHANGELOG.md) · [Mac App Store submission guide](Release/SUBMISSION.md)

Isleline is licensed under the [MIT License](LICENSE).
