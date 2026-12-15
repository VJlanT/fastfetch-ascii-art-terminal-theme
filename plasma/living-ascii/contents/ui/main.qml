/*
    Living ASCII: the Plasma side. Everything is drawn by AsciiView; the picture to
    show arrives in the "Picture" setting, written by `wall` (wall live on).
*/
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support

WallpaperItem {
    id: root

    AsciiView {
        anchors.fill: parent
        cfg: root.configuration
        pictureJson: root.configuration.Picture || ""
        // music pulse: start `wall audio`, the sound level helper (it stops by itself)
        onNeedAudio: run.connectSource("sh -c 'setsid -f \"$HOME/.local/bin/wall\" audio >/dev/null 2>&1' #" + Date.now())
    }
    P5Support.DataSource {
        id: run
        engine: "executable"
        onNewData: source => disconnectSource(source)
    }
}
