// Run by osascript using JavaScript for Automation. The browser probe runs
// only in YouTube player tabs and guards against navigation during a command.
const applications = {
    spotify: "com.spotify.client",
    chrome: "com.google.Chrome",
    safari: "com.apple.Safari"
};

function youtubeID(address) {
    const page = /^https:\/\/(?:www\.|m\.)?youtube\.com(?=\/)([^#]*)/i.exec(address);
    if (!page) return "";
    const [path, query = ""] = page[1].split("?");
    const id = path === "/watch" ? /(?:^|&)v=([\w-]+)(?:&|$)/.exec(query)?.[1]
        : /^\/(?:shorts|live|embed)\/([\w-]+)\/?$/.exec(path)?.[1];
    return id && /^[\w-]{11}$/.test(id) ? id : "";
}

function youtubePlayer(expectedID, action, expectedPage) {
    const id = (location.pathname === "/watch" ? new URLSearchParams(location.search).get("v")
        : /^\/(?:shorts|live|embed)\/([\w-]+)\/?$/.exec(location.pathname)?.[1]);
    if (!/^(?:www\.|m\.)?youtube\.com$/i.test(location.hostname) || id !== expectedID) return "";
    const activeShort = document.querySelector("ytd-reel-video-renderer[is-active] video");
    const video = activeShort || document.querySelector("#movie_player video.html5-main-video");
    if (!video || video.ended || video.readyState < 2 || !video.currentSrc) return "";
    if (action) {
        if (String(performance.timeOrigin) !== expectedPage) return "";
        if (action === "pause") video.pause();
        if (action === "play" && video.paused) video.play().catch(() => {});
        return "ok";
    }
    const title = (document.title || navigator.mediaSession?.metadata?.title || "")
        .replace(/\s*[-–—]\s*YouTube\s*$/i, "").trim();
    if (!title || title === "YouTube") return "";
    return JSON.stringify({
        title: title.slice(0, 300),
        playing: !video.paused,
        page: String(performance.timeOrigin)
    });
}

function spotify(app, action, previous) {
    const state = app.playerState();
    if (state !== "playing" && state !== "paused") return null;
    const track = app.currentTrack;
    const id = track.id();
    const title = track.name()?.trim();
    if (!id || !title) return null;
    if (action) {
        if (id !== previous) return null;
        if (action === "pause" && state === "playing") app.pause();
        if (action === "play" && state === "paused") app.play();
        return true;
    }
    const artist = track.artist() || "";
    return { id, title: title.slice(0, 300), detail: artist.slice(0, 200), playing: state === "playing" };
}

function youtube(app, source, action, previous) {
    const windows = app.windows();
    let playing = null;
    let paused = null;
    for (const window of windows) {
        const windowID = String(window.id());
        if (action && previous.split(":")[0] !== windowID) continue;
        const tabs = window.tabs();
        for (const [index, tab] of tabs.entries()) {
            try {
                const videoID = youtubeID(tab.url() || "");
                if (!videoID) continue;
                const tabID = source === "chrome" ? String(tab.id()) : String(index + 1);
                const prefix = [windowID, tabID, videoID].join(":") + ":";
                if (action && !previous.startsWith(prefix)) continue;
                const page = action ? previous.slice(prefix.length) : "";
                const javascript = "(" + youtubePlayer.toString() + ")("
                    + [videoID, action, page].map(value => JSON.stringify(value)).join(",") + ")";
                const data = source === "chrome" ? tab.execute({ javascript })
                    : app.doJavaScript(javascript, { in: tab });
                if (!data) continue;
                if (action) return data === "ok";
                const { title, playing: isPlaying, page: identity } = JSON.parse(data);
                const item = { id: prefix + identity, title, detail: "", playing: isPlaying };
                if (isPlaying && item.id === previous) return item;
                if (isPlaying && !playing) playing = item;
                if (!isPlaying && item.id === previous) paused = item;
            } catch (_) {
                // A tab may close, navigate, or reject script execution during a poll.
            }
        }
    }
    return playing || paused;
}

function queryPlayback([source, previous = "", action = ""]) {
    if (!Object.prototype.hasOwnProperty.call(applications, source)) return "null";
    if (!["", "play", "pause"].includes(action)) return "null";
    const app = Application(applications[source]);
    if (!app.running()) return "null";
    try {
        return JSON.stringify(source === "spotify" ? spotify(app, action, previous)
            : youtube(app, source, action, previous));
    } catch (_) {
        return "null";
    }
}
