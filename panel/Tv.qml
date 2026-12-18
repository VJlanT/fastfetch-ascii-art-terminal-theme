/*
    The sidebar's TV: one terminal (TvTerminal.qml, running your shell) in one of three
    frames, swapped like a carousel (swipe, the dots, or < >). Changing the frame never
    restarts the shell: only the case around the same terminal changes.
      classic   plain black with a thin border
      tv        a small flat TV: rounded case, scanlines, glass
      retro     a green phosphor screen: the terminal on slightly curved glass (crt.frag)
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
    property color dim: "#555555"
    // folded: only its bottom bar shows (the shell keeps running behind)
    property bool open: true
    readonly property var styles: ["classic", "tv", "retro"]
    readonly property bool typing: term.status === Loader.Ready && term.item.typing
    readonly property int shellPid: term.status === Loader.Ready ? term.item.shellPid : 0
    signal leave()
    signal switchStyle(int dir)
    function enter() { if (term.status === Loader.Ready) term.item.forceActiveFocus(); }

    // where the screen is, in each frame
    // every look takes the same box (a terminal's proportions); the tv and the monitor
    // draw their case inside it, around a smaller screen
    readonly property real boxH: Math.round(width * 0.6)
    readonly property var scr: style === "tv"
        ? Qt.rect(8, 8, width - 16, boxH - 16)
        : Qt.rect(0, 0, width, boxH)
    property real capY: open ? boxH + 6 : 0
    implicitHeight: capY + 18
    Behavior on capY { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    Behavior on implicitHeight { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

    // ---- the frames --------------------------------------------------------------------
    Rectangle {                                              // tv: a flat rounded case
        width: parent.width; height: tv.boxH
        visible: tv.open
        opacity: tv.style === "tv" ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 } }
        radius: 12
        color: "#0c0c0c"
        border.width: 1
        border.color: tv.typing ? tv.accent : "#262626"
    }
    Rectangle {                                              // the screen's background (and classic's box)
        x: tv.scr.x; y: tv.scr.y; width: tv.scr.width; height: tv.scr.height
        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        id: glass
        visible: tv.open
        color: "#000000"
        radius: tv.style === "retro" ? 6 : tv.style === "tv" ? 7 : 2
        border.width: tv.style === "tv" ? 0 : 1
        border.color: tv.typing ? tv.accent : tv.style === "retro" ? "#16261a" : "#2a2a2a"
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

    // ---- the bottom bar: closes the sidebar's frame, like its top bar ------------------
    //   └─[ $ liv n ]───────────────────────[ ■ □ □ classic ]─┘
    Item {
        x: 0
        y: tv.capY
        width: tv.width
        height: 18
        Text {                                               // └─[ what the menu ran, or an error ]
            id: capLeft
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            width: Math.min(implicitWidth, parent.width - right.width - 24)
            font.family: tv.fontName; font.pixelSize: 14
            textFormat: Text.StyledText
            elide: Text.ElideRight
            color: tv.dim
            text: "└─[ " + tv.captionText + "<font color=\"" + tv.dim + "\"> ]</font>"
        }
        Text {                                               // the line between, to the right part
            anchors { left: capLeft.right; right: right.left; verticalCenter: parent.verticalCenter }
            clip: true
            font.family: tv.fontName; font.pixelSize: 14
            color: tv.dim
            text: "─".repeat(120)
        }
        Row {
            id: right
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            Text { font.family: tv.fontName; font.pixelSize: 14; color: tv.dim; text: "[ " }
            Row {                                            // which look: click a square
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5
                Repeater {
                    model: tv.styles
                    Rectangle {
                        required property var modelData
                        required property int index
                        width: 7; height: 7                  // the look on now is filled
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
                width: nameWidth.advanceWidth                // the squares never move
                font.family: tv.fontName; font.pixelSize: 14
                color: "#8a8a8a"
                text: " " + tv.style
                TextMetrics { id: nameWidth; font.family: tv.fontName; font.pixelSize: 14; text: " classic" }
            }
            Text { font.family: tv.fontName; font.pixelSize: 14; color: tv.dim; text: " ]─┘" }
        }
    }
}
