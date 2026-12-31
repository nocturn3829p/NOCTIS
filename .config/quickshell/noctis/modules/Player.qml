pragma ComponentBehavior: Bound
import Quickshell
import QtQuick
import "../components"
import "../services"

Card {
    id: music
    height: 146
    property var track: N.player
    ColorQuantizer {
        id: coverColors
        source: art.source
        depth: 1
        rescaleSize: 48
    }
    color: coverColors.colors.length ? Qt.tint(N.c.card, Qt.alpha(coverColors.colors[0], 0.18)) : N.c.card
    Image {
        id: art
        x: 12
        y: 12
        width: 68
        height: 68
        fillMode: Image.PreserveAspectCrop
        source: music.track?.trackArtUrl || ""
        asynchronous: true
    }
    LabelText {
        x: 94
        y: 18
        width: parent.width - 110
        text: music.track?.trackTitle || "MPRIS"
        font.bold: true
    }
    LabelText {
        x: 94
        y: 44
        width: parent.width - 110
        text: music.track?.trackArtist || "Sem reprodução"
        color: N.c.muted
    }
    Level {
        id: progress
        x: 12
        y: 80
        width: parent.width - 24
        to: music.track?.length || 1
        enabled: !!music.track?.canSeek
        onMoved: music.track.position = value
    }
    Timer {
        interval: 1000
        running: music.visible && !!music.track
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!progress.pressed)
            progress.value = music.track?.position || 0
    }
    Row {
        x: 12
        y: 105
        enabled: !!music.track
        Tile {
            symbol: "skip_previous"
            onClicked: music.track.previous()
        }
        Tile {
            symbol: music.track?.isPlaying ? "pause" : "play_arrow"
            onClicked: music.track.togglePlaying()
        }
        Tile {
            symbol: "skip_next"
            onClicked: music.track.next()
        }
        Level {
            visible: !!music.track?.volumeSupported
            width: music.width - 165
            value: music.track?.volume || 0
            onMoved: music.track.volume = value
        }
    }
}
