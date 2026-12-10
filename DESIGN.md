# Isleline design system

## Surfaces

The **compact island** aligns with a camera notch or sits below the menu bar on a display without one. It shows short state changes and can reserve space on either side of a physical cutout. The **expanded island** puts Today, Audio, Focus and Shelf within one click. The **dashboard** uses the same pages in a resizable window and provides Settings and About.

The compact island shows temporary volume, audio output and power notices ahead of playback and timer status. When idle, the compact content follows the icon and battery settings. Keep essential controls available in the dashboard for users who disable the island or hover.

## Color and typography

| Token | Approximate color | Use |
| --- | --- | --- |
| `Ink.background` | `#0C1216` | Window and island foundation |
| `Ink.panelTop` | `#131E21` | Expanded island upper surface |
| `Ink.surface` | `#1A262B` | Raised content surfaces |
| `Ink.primary` | `#F0F7F7` | Primary labels and values |
| `Ink.secondary` | `#A8BDC4` | Descriptions and secondary actions |
| `Ink.mint` | `#99F2CF` | Today, Shelf, system state and the Isleline mark |
| `Ink.lilac` | `#C9BFFF` | Audio and media settings |
| `Ink.amber` | `#FFD496` | Focus and time-based activity |

[Design.swift](Isleline/Design.swift) defines the shared palette, cards, metric labels, buttons and meters. Use the macOS system typeface and SF Symbols used in the app. Keep text labels or accessible names for icon controls. Leave enough space for longer translations rather than reducing text size.

## Identity and images

The rounded mint app icon and the compact glyph are the project’s own assets. [App icon](Isleline/Resources/Assets.xcassets/AppIcon.appiconset/) · [Status glyph](Isleline/Resources/Assets.xcassets/StatusGlyph.imageset/)

The public images show the dashboard and expanded island with fixture data. The same four views are available as full-size App Store PNGs and optimized previews. Use descriptive alt text that names the view and its main action. [Original screenshots](Release/Screenshots/) · [Website previews](Release/site/assets/)

## Interaction checks

Verify UI changes on a display with and without a notch, with hover on and off, and with the dashboard active. Test keyboard navigation and VoiceOver labels on changed controls. Check reduced motion and appearance in full-screen Spaces. Show a clear explanation whenever a control such as volume is unavailable.
