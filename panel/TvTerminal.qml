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
    signal leave()

    font.family: fontFamily
    font.pixelSize: fontPx
    colorScheme: "WhiteOnBlack"
    blinkingCursor: true
    session: QMLTermSession {
        id: sess
        shellProgram: term.shell
        initialWorkingDirectory: String(StandardPaths.writableLocation(StandardPaths.HomeLocation)).replace(/^file:\/\//, "")
        onFinished: restart.start()
    }
    Timer { id: restart; interval: 600; onTriggered: sess.startShellProgram() }
    // the shell starts once the terminal has its real size: a prompt printed into a
    // screen not laid out yet wraps, and the cursor lands on top of it
    Timer {
        id: begin; interval: 100; repeat: true; running: true
        onTriggered: if (term.width > 100 && term.height > 60) { running = false; sess.startShellProgram(); }
    }

    // Esc: back to the menu (before the terminal sees it)
    Keys.priority: Keys.BeforeItem
    Keys.onPressed: (e) => { if (e.key === Qt.Key_Escape) { e.accepted = true; term.leave(); } }

    function type(text) { sess.sendText(text); }
}
