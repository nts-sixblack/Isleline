function require(condition, message) {
    if (!condition) throw new Error(message);
}

function run() {
    require(youtubeID("https://www.youtube.com/watch?list=example&v=dQw4w9WgXcQ") === "dQw4w9WgXcQ",
        "Read the video ID from a watch page");
    require(youtubeID("https://www.youtube.com.example.org/watch?v=dQw4w9WgXcQ") === "",
        "Reject other hosts");
    require(youtubeID("https://www.youtube.com/shorts/dQw4w9WgXcQ") === "dQw4w9WgXcQ",
        "Read the video ID from a Shorts page");

    let spotifyState = "playing";
    const spotifyApp = {
        playerState: () => spotifyState,
        currentTrack: {
            id: () => "spotify:track:one",
            name: () => 'Bài hát "mới"',
            artist: () => "Nghệ sĩ"
        },
        pause: () => { spotifyState = "paused"; },
        play: () => { spotifyState = "playing"; }
    };
    const song = spotify(spotifyApp, "", "");
    require(song.title === 'Bài hát "mới"' && song.playing, "Read a Spotify title and playing state");
    require(spotify(spotifyApp, "pause", "spotify:track:old") === null && spotifyState === "playing",
        "Ignore a click for a Spotify track that has already changed");
    require(spotify(spotifyApp, "pause", song.id) && spotifyState === "paused", "Pause the same Spotify track");
    require(spotify(spotifyApp, "play", song.id) && spotifyState === "playing", "Resume the same Spotify track");

    function tab(id, page, initiallyPaused) {
        const location = { hostname: "www.youtube.com", pathname: "/shorts/dQw4w9WgXcQ" };
        const video = {
            currentSrc: "stream",
            readyState: 4,
            paused: initiallyPaused,
            pause() { this.paused = true; },
            play() { this.paused = false; return Promise.resolve(); }
        };
        const document = {
            title: "Tiêu đề đang phát - YouTube",
            querySelector: selector => selector === "#movie_player video.html5-main-video" ? video : null
        };
        return {
            video,
            id: () => id,
            url: () => "https://" + location.hostname + location.pathname,
            execute: ({ javascript }) => Function("location", "document", "performance", "navigator",
                "return " + javascript)(location, document, { timeOrigin: page }, {})
        };
    }

    const paused = tab(8, 100, true);
    const active = tab(9, 101, false);
    const browser = {
        windows: () => [{ id: () => 4, tabs: () => [paused, active] }],
        doJavaScript: (javascript, { in: target }) => target.execute({ javascript })
    };
    for (const source of ["chrome", "safari"]) {
        const item = youtube(browser, source, "", "");
        require(item.title === "Tiêu đề đang phát" && item.playing, "Read the actual playing tab");
        require(youtube(browser, source, "pause", item.id.replace(/101$/, "99")) === null && !active.video.paused,
            "Ignore a click after a tab reload");
        require(youtube(browser, source, "pause", item.id) && active.video.paused, "Pause the selected tab");
        require(paused.video.paused && youtube(browser, source, "", "") === null,
            "Never surface an unrelated paused tab");
        require(youtube(browser, source, "", item.id)?.playing === false, "Keep the tab so playback can resume");
        require(youtube(browser, source, "play", item.id) && !active.video.paused, "Resume the selected tab");
    }

    return "PASS: external playback titles, pause/resume, stale commands, and YouTube tab identity";
}
