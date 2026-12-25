import QtQuick
import QtMultimedia
// The MP4 live wallpaper. Loaded only while one is set.
Item { id: r; property bool playing: true
    MediaPlayer { id: mp; source: Theme.live ? "file://" + encodeURI(Theme.live.file) : ""; loops: MediaPlayer.Infinite; playbackRate: Theme.live ? Theme.live.speed || 1 : 1; videoOutput: out
        onSourceChanged: if (r.playing) play() }
    VideoOutput { id: out; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop }
    onPlayingChanged: playing ? mp.play() : mp.pause()
    Component.onCompleted: if (playing) mp.play() }
