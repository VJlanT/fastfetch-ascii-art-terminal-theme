/*
    The sidebar's TV: a real terminal (qmltermwidget) running a shell, by default yours
    ($SHELL), or the one given with `wall panel shell PATH`. Loaded by wall-panel.qml
    only when the QMLTermWidget module is there; without it the TV shows the old footer.
    Esc gives the keyboard back to the menu; the shell starts again if it ends (exit).
*/
import QtQuick
import QtCore
import QMLTermWidget

QMLTermWidget {
    id: term
    property string shell: ""
    property string fontFamily: "monospace"
    property int fontPx: 9
    property bool typing: activeFocus
    property int shellPid: 0                  // to hide the cursor while you are not typing in it
    signal leave()

    font.family: fontFamily
    font.pixelSize: fontPx
    colorScheme: "WhiteOnBlack"
    blinkingCursor: true
    session: QMLTermSession {
        id: sess
        // started hidden: the cursor-off code is printed before the shell takes over,
        // so it never shows before you type in it (wall panel cursor shows it then)
        shellProgram: "/bin/sh"
        shellProgramArgs: ["-c", "printf '\\033[?25l'; exec \"$1\"", "sh", term.shell || "/bin/sh"]
        initialWorkingDirectory: String(StandardPaths.writableLocation(StandardPaths.HomeLocation)).replace(/^file:\/\//, "")
        onFinished: restart.start()
    }
    Timer { id: restart; interval: 600; onTriggered: { sess.startShellProgram(); pid.start(); } }
    Timer { id: pid; interval: 300; onTriggered: term.shellPid = sess.getShellPID() }
    // the shell starts once the terminal has its real size: a prompt printed into a
    // screen not laid out yet wraps, and the cursor lands on top of it
    Timer {
        id: begin; interval: 100; repeat: true; running: true
        onTriggered: if (term.width > 100 && term.height > 60) { running = false; sess.startShellProgram(); pid.start(); }
    }

    // Esc: back to the menu (before the terminal sees it); copy and paste as in Konsole
    Keys.priority: Keys.BeforeItem
    Keys.onPressed: (e) => {
        const cs = (e.modifiers & Qt.ControlModifier) && (e.modifiers & Qt.ShiftModifier);
        if (e.key === Qt.Key_Escape) { e.accepted = true; term.leave(); }
        else if (cs && e.key === Qt.Key_C) { e.accepted = true; term.copyClipboard(); }
        else if (cs && e.key === Qt.Key_V) { e.accepted = true; term.pasteClipboard(); }
        else if ((e.modifiers & Qt.ShiftModifier) && e.key === Qt.Key_Insert) { e.accepted = true; term.pasteClipboard(); }
    }

    // the mouse: the terminal does not take it by itself. Drag selects, a double click
    // selects a word, the middle button pastes the selection, the right one the clipboard.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: Qt.IBeamCursor
        onPressed: (m) => {
            term.forceActiveFocus();
            if (m.button === Qt.MiddleButton) term.pasteSelection();
            else if (m.button === Qt.RightButton) term.pasteClipboard();
            else term.simulateMousePress(m.x, m.y, m.button, m.buttons, m.modifiers);
        }
        onPositionChanged: (m) => { if (m.buttons & Qt.LeftButton) term.simulateMouseMove(m.x, m.y, Qt.LeftButton, m.buttons, m.modifiers); }
        onReleased: (m) => { if (m.button === Qt.LeftButton) term.simulateMouseRelease(m.x, m.y, m.button, m.buttons, m.modifiers); }
        onDoubleClicked: (m) => term.simulateMouseDoubleClick(m.x, m.y, m.button, m.buttons, m.modifiers)
        onWheel: (w) => term.simulateWheel(w.x, w.y, w.buttons, w.modifiers, w.angleDelta)
    }

    function type(text) { sess.sendText(text); }
}
