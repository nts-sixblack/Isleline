# App Review notes

Isleline is a macOS utility that fits around the camera notch. The dashboard opens on first launch. After that, click the island to expand or collapse it, or open its **…** menu and choose **Open Isleline Dashboard**, **Settings**, or **Quit Isleline**. The island appears beneath the menu bar on displays without a camera notch.

Suggested review steps

1. On **Today**, check the current sound output and try the volume slider. External devices with fixed volume display an explanatory message. On a desktop Mac, the battery card shows the power context.
2. Open **Audio → Add audio** and choose an MP3, M4A, WAV, or another local audio file supported by macOS. Press pause, resume, or drag the playback slider. The island shows the track while it plays. Toggle Show now playing in Settings to hide the indicator.
3. In **Focus**, enter a note. In **Settings**, change Focus duration to 1 minute and optionally enable timer notifications. Start the timer, pause, resume, or let it complete. Timer notifications require the user's approval.
4. In **Shelf**, drop a local regular file or click **Add files**. In the file's actions menu, save a copy or remove it. Isleline keeps a copy in its app container.
5. In **Settings**, choose **Open at login** if you want to test the launch-on-login flow. Registration uses the public Service Management API and starts with the setting disabled. The app can be quit from the island’s context menu.
6. To test optional playback integration, start a track in Spotify desktop or play a YouTube video in Chrome or Safari. Connect the running source in **Settings → Spotify and YouTube** and allow Automation. For YouTube, first enable the browser’s **Allow JavaScript from Apple Events** setting. Enable **Show now playing** under **Automatic activity**, verify the title, try play/pause and disconnect the source when finished.

No Isleline account or review credentials are required. Local audio and all other core features can be tested without Spotify or a browser connection. Isleline uses App Sandbox. It has no advertising, in-app purchases, tracking, or backend service.

The optional Spotify and YouTube connections use Apple Events to read playback titles locally and send play/pause to Spotify, Chrome, or Safari. Users connect each source separately in Settings and grant macOS Automation permission. Browser connections inspect tab URLs to find supported YouTube player pages and query playback on those pages. The `com.apple.security.temporary-exception.apple-events` entitlement scopes Apple Events to `com.spotify.client`, `com.google.Chrome`, and `com.apple.Safari`.
