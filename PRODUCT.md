# Isleline product

Isleline puts frequently used Mac controls in the space around the camera notch. A collapsed island lets you glance at an active timer, playback, or a change in volume or power. Expanding it gives you the four main tools. The dashboard provides the same core pages with room for longer lists and settings.

## Platform and audience

Isleline is a native Mac app for macOS 14 and later, distributed as a Universal binary for Apple silicon and Intel. It supports notched MacBooks, Macs without a notch, and external displays. English and Vietnamese interfaces use the app language selected in macOS. The GitHub release is free and the source is available under MIT.

## User workflows

| User task | Entry point | Behavior |
| --- | --- | --- |
| Check time, power and volume | Today or the compact island | Show available battery and output information. Volume and mute controls depend on the output device. |
| Manage current media | Audio | Play imported files with seek and skip. Connected Spotify and YouTube sources supply titles and play/pause. macOS 14.2 and later can report the app producing audio via Core Audio. |
| Work or take a break | Focus | Start a focus or break timer, save a quick note and optionally request a completion notification. |
| Keep files at hand | Shelf | Make local copies of selected or dropped files. Open, drag, save or remove those copies. |
| Choose how the app appears | Settings | Control placement, hover, full-screen visibility, compact content, activity notices and launch at login. |

## Defaults and permissions

The dashboard is shown on first launch. By default, Isleline prefers a notched display, expands on hover and keeps the island out of full-screen Spaces. Login startup, timer notifications and Spotify or YouTube connections are opt-in. Changing displays or waking the Mac repositions the island. If the island is hidden, reopening Isleline brings back its settings.

The app is sandboxed. Local file imports use the system file picker or a drag from Finder. Notes, timer state, imported files and settings stay on the Mac. The optional media connections use macOS Automation permissions. [User guide](docs/USAGE.md) · [Privacy policy](docs/PRIVACY.md)
