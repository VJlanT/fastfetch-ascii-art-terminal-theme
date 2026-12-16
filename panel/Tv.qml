/*
    The sidebar's TV: one terminal (TvTerminal.qml, running your shell) in one of three
    frames, swapped like a carousel (swipe, the dots, or < >). Changing the frame never
    restarts the shell: only the case around the same terminal changes.
      classic   plain black with a thin border
      tv        a small flat TV: rounded case, scanlines, glass
      retro     an old monochrome computer monitor: beige case, green phosphor on
                curved glass (crt.frag)
*/
import QtQuick

Item {
    id: tv
    property string style: "classic"
    property color accent: "white"
    property string fontName: "monospace"
    property string shell: ""
    property string shellName: "shell"
    property string captionText: ""
    readonly property var styles: ["classic", "tv", "retro"]
    readonly property bool typing: term.status === Loader.Ready && term.item.typing
    signal leave()
    signal switchStyle(int dir)
    function enter() { if (term.status === Loader.Ready) term.item.forceActiveFocus(); }

    // where the screen is, in each frame
    // every look takes the same box (a terminal's proportions); the tv and the monitor
    // draw their case inside it, around a smaller screen
    readonly property real boxH: Math.round(width * 0.6)
    readonly property real crtW: width                          // (the monitor fills the box)
    readonly property real crtX: 0
    readonly property real crtCase: boxH
    readonly property var scr: style === "retro"
        ? Qt.rect(16, 13, width - 32, boxH - 13 - 32)
        : style === "tv"
        ? Qt.rect(8, 8, width - 16, boxH - 16)
        : Qt.rect(0, 0, width, boxH)
    readonly property real capY: boxH + 6
    implicitHeight: capY + 18
    Behavior on implicitHeight { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

    // ---- the frames --------------------------------------------------------------------
    Rectangle {                                              // tv: a flat rounded case
        width: parent.width; height: tv.boxH
        opacity: tv.style === "tv" ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 } }
        radius: 12
        color: "#0c0c0c"
        border.width: 1
        border.color: tv.typing ? tv.accent : "#262626"
    }
    Item {                                                   // retro: an old monochrome monitor
        x: tv.crtX; width: tv.crtW; height: tv.crtCase
        opacity: tv.style === "retro" ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 } }
        Rectangle {                                          // the beige plastic case
            anchors.fill: parent
            radius: 14
            border.width: 1; border.color: "#9c9586"
            gradient: Gradient {
                GradientStop { position: 0; color: "#e2ddd0" }
                GradientStop { position: 1; color: "#c3bcac" }
            }
        }
        Rectangle {                                          // the recessed ring around the glass
            x: tv.scr.x - tv.crtX - 8; y: tv.scr.y - 8
            width: tv.scr.width + 16; height: tv.scr.height + 16
            radius: 18
            color: "#2a2924"
            border.width: 2; border.color: "#b2ab9b"
        }
        Item {                                               // the strip under the glass
            x: 18; y: tv.scr.y + tv.scr.height + 8
            width: tv.crtW - 36; height: 20
            Text {                                           // the badge
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                text: "LIV"
                font.family: tv.fontName; font.pixelSize: 12; font.bold: true; font.letterSpacing: 3
                color: "#6e685b"
                style: Text.Raised; styleColor: "#f2eee4"
            }
            Row {                                            // vent slots
                anchors.centerIn: parent
                spacing: 5
                Repeater {
                    model: 9
                    Rectangle { width: 3; height: 14; radius: 1.5; color: "#9e9789" }
                }
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 10
                Rectangle {                                  // the power light: green, bright while typing
                    anchors.verticalCenter: parent.verticalCenter
                    width: 7; height: 7
                    color: tv.typing ? "#5dff7a" : "#2f7a3c"
                    border.width: 1; border.color: "#5f5a4f"
                    Behavior on color { ColorAnimation { duration: 200 } }
                }
                Rectangle {                                  // the power button
                    width: 26; height: 14; radius: 3
                    color: "#d6d0c2"
                    border.width: 1; border.color: "#8f897b"
                }
            }
        }
    }
    Rectangle {                                              // the screen's background (and classic's box)
        x: tv.scr.x; y: tv.scr.y; width: tv.scr.width; height: tv.scr.height
        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        id: glass
        color: "#000000"
        radius: tv.style === "retro" ? 12 : tv.style === "tv" ? 7 : 2
        border.width: tv.style === "classic" ? 1 : 0
        border.color: tv.typing ? tv.accent : "#3a3a3a"
        clip: true

        Loader {                                             // the terminal itself
            id: term
            anchors { fill: parent; margins: tv.style === "retro" ? 12 : 6 }
            Component.onCompleted: setSource("TvTerminal.qml", {shell: tv.shell, fontFamily: tv.fontName, fontPx: 14})
            onLoaded: item.leave.connect(() => tv.leave())
        }
        Text {
            visible: term.status === Loader.Error
            anchors.centerIn: parent
            text: "no terminal here: install qmltermwidget"
            font.family: tv.fontName; font.pixelSize: 12
            color: "#555555"
        }
        Column {                                             // tv: faint scanlines
            anchors.fill: parent
            enabled: false
            opacity: tv.style === "tv" ? 1 : 0
            Repeater {
                model: Math.max(0, Math.floor(glass.height / 3))
                Item { width: glass.width; height: 3
                    Rectangle { width: parent.width; height: 1; color: "#000000"; opacity: 0.35 } }
            }
        }
        Rectangle {                                          // tv: the glass's reflection
            anchors.fill: parent
            enabled: false
            radius: parent.radius
            opacity: tv.style === "tv" ? 1 : 0
            gradient: Gradient {
                GradientStop { position: 0; color: "#0dffffff" }
                GradientStop { position: 0.35; color: "#00ffffff" }
            }
        }
        // retro: the terminal drawn again on curved glass
        ShaderEffectSource {
            id: termImage
            sourceItem: term
            hideSource: tv.style === "retro"
            live: tv.style === "retro"
            visible: false
        }
        ShaderEffect {
            x: term.x; y: term.y; width: term.width; height: term.height
            visible: tv.style === "retro"
            enabled: false
            property var src: termImage
            property real time: 0
            property size size: Qt.size(width, height)
            property vector4d tint: Qt.vector4d(0.36, 1.0, 0.48, 1.0)     // green phosphor
            NumberAnimation on time { from: 0; to: 3600; duration: 3600000; loops: Animation.Infinite; running: tv.style === "retro" }
            fragmentShader: Qt.resolvedUrl("shaders/crt.frag.qsb")
        }
        // a click on the screen: type in it; a swipe: the next / previous frame
        MouseArea {
            anchors.fill: parent
            enabled: !tv.typing
            property real startX: 0
            onPressed: (m) => startX = m.x
            onReleased: (m) => {
                const dx = m.x - startX;
                if (Math.abs(dx) > 40) tv.switchStyle(dx < 0 ? 1 : -1);
                else tv.enter();
            }
            onWheel: (w) => { if (Math.abs(w.angleDelta.x) > 60) tv.switchStyle(w.angleDelta.x < 0 ? 1 : -1); }
        }
    }

    // ---- the caption: what the menu ran, the frame dots, the shell and its light ------
    Item {
        x: 2
        y: tv.capY
        width: tv.width - 2 * x
        height: 16
        Text {
            anchors { left: parent.left; right: right.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            font.family: tv.fontName; font.pixelSize: 12
            textFormat: Text.StyledText
            elide: Text.ElideRight
            text: tv.captionText
        }
        Row {
            id: right
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 10
            Row {                                            // which frame: click a dot
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5
                Repeater {
                    model: tv.styles
                    Rectangle {
                        required property var modelData
                        required property int index
                        width: 7; height: 7                  // squares: the look on now is filled
                        anchors.verticalCenter: parent.verticalCenter
                        color: tv.style === modelData ? tv.accent : "transparent"
                        border.width: 1
                        border.color: tv.style === modelData ? tv.accent : "#4a4a4a"
                        MouseArea {
                            anchors { fill: parent; margins: -5 }
                            onClicked: tv.switchStyle(index - tv.styles.indexOf(tv.style))
                        }
                    }
                }
            }
            Text {                                           // the look's name, in a fixed width:
                anchors.verticalCenter: parent.verticalCenter  // the squares never move
                width: nameWidth.advanceWidth
                font.family: tv.fontName; font.pixelSize: 11
                color: "#8a8a8a"
                text: tv.style
                TextMetrics { id: nameWidth; font.family: tv.fontName; font.pixelSize: 11; text: "classic" }
            }
        }
    }
}
