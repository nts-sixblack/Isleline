# Contributing to Isleline

## Set up and verify a change

Use **Xcode 26.2 or later** and select it as your active developer directory if you have multiple Xcode installations. Isleline runs on macOS 14 or later. Clone your fork, open `Isleline.xcodeproj`, and run the shared **Isleline** scheme. The Debug build uses ad hoc signing by default.

From the repository root, run:

```sh
Scripts/check.sh
xcodebuild -project Isleline.xcodeproj -scheme Isleline -configuration Debug \
  -destination 'platform=macOS' -derivedDataPath DerivedData build
```

`Scripts/check.sh` runs Swift checks for the focus timer and file storage, JavaScript for Automation checks against mock playback sources, and property-list validation. For island, audio, and permissions changes, also test the affected workflow on a Mac. Include the macOS version and display or audio setup when it matters.

## Work in the right layer

- `IslelineApp.swift` owns the app menu, dashboard window, and macOS file dialogs. `IslandController.swift` positions and animates the panel across displays and Spaces.
- `Dashboard.swift`, `IslandView.swift` and `Pages.swift` share the same app model and visual components in `Design.swift`.
- `AppModel.swift` coordinates preferences, timer and alerts. `Domain.swift` contains timer state. `ShelfStore.swift` owns imported copies and exports.
- `SystemAudio.swift` and `LocalPlayer.swift` handle Core Audio and AVFoundation. `ExternalMedia.swift` and `Resources/ExternalPlayback.js` handle optional Spotify and browser playback.
- User-facing strings are in `Isleline/Resources/{en,vi}.lproj/Localizable.strings`. Update both localizations when labels or instructions change. Check keyboard focus, VoiceOver names, narrow panels and longer Vietnamese strings for UI changes.

## Update screenshots

Attach before and after images when a change affects the UI. Capture only sample content. The existing Debug preview harness creates four App Store images from fixture data. Run this in a signed-in macOS desktop session after the Debug build above, and allow screen capture if macOS requests it.

```sh
DerivedData/Build/Products/Debug/Isleline.app/Contents/MacOS/Isleline \
  --export-previews "$PWD/Release/Screenshots"
```

The original PNGs are 2880 × 1800. Optimized 1600 × 1000 copies serve the README and support site. After refreshing the originals, use `cwebp` to refresh the published previews:

```sh
for image in Release/Screenshots/*.png; do
  name=$(basename "$image" .png)
  cwebp -q 90 -resize 1600 1000 "$image" -o "Release/site/assets/$name.webp"
done
```

The site icon mirrors `Isleline/Resources/Assets.xcassets/AppIcon.appiconset/icon-128.png`. If the icon changes, update `Release/site/assets/icon.png` as well.

## Report an issue or open a pull request

Search [existing issues](https://github.com/nts-sixblack/Isleline/issues) first. Include reproduction steps, expected and actual behavior, the Isleline version in **About**, your macOS version and CPU architecture, and any useful display or audio details. GitHub issues are public, so omit private files, notes and playback titles.

In a pull request, describe the user-visible change and how you verified it. For user-facing changes, update the relevant guides and the Unreleased section of the [changelog](CHANGELOG.md). Contributions are provided under the project’s [MIT License](LICENSE).

## Package a GitHub release

Run `Scripts/build-release.sh` from the repository root. It creates a Universal DMG and ZIP plus `SHA256SUMS.txt` in `Build/dist/` and verifies the app’s architectures and ad hoc signature. The DMG includes an Applications shortcut and `READ ME FIRST.txt`.

For a new release, update `MARKETING_VERSION` and increment `CURRENT_PROJECT_VERSION` in `Config/App.xcconfig`, update the changelog, and tag the release commit as `v<MARKETING_VERSION>`. A pushed tag runs checks, builds the packages and publishes the GitHub release through [.github/workflows/release.yml](.github/workflows/release.yml). See the separate [App Store checklist](Release/SUBMISSION.md) for publisher signing and submission.
