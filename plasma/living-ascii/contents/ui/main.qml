/*
    Living ASCII: the Plasma side. Everything is drawn by AsciiView; the picture to
    show arrives in the "Picture" setting, written by `wall` (wall live on).
*/
import QtQuick
import org.kde.plasma.plasmoid

WallpaperItem {
    id: root

    AsciiView {
        anchors.fill: parent
        cfg: root.configuration
        pictureJson: root.configuration.Picture || ""
    }
}
