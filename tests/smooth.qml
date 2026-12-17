// One smoothness scenario for tests/smooth.py: the living wallpaper alone, with steps
// (settings, picture) at given times, and a small capture of every frame shown.
// Arguments (after --): the scenario file (JSON) and the folder for the frames.
import QtQuick
import QtQuick.Window
import "../plasma/living-ascii/contents/ui"

Window {
    id: win
    width: 480; height: 270; visible: true; color: "black"
    readonly property var args: Qt.application.arguments
    function read(path) { const x = new XMLHttpRequest(); x.open("GET", "file://" + path, false); x.send(); return x.responseText; }
    readonly property var plan: JSON.parse(read(args[args.length - 2]))
    readonly property string out: args[args.length - 1]
    property real t0: Date.now()
    property int next: 0

    AsciiView { id: v; anchors.fill: parent; cfg: ({}) }

    function step(s) {
        if (s.cfg) v.cfg = s.cfg;                    // settings first, then the picture, as wall does
        if (s.picture) v.pictureJson = JSON.stringify(s.picture);
    }
    Timer {
        interval: 50; repeat: true; running: true
        onTriggered: {
            const now = Date.now() - win.t0;
            while (win.next < win.plan.steps.length && win.plan.steps[win.next].at * 1000 <= now)
                win.step(win.plan.steps[win.next++]);
            if (now >= win.plan.capture * 1000) {
                const name = win.out + "/" + String(Math.round(now)).padStart(6, "0") + ".png";
                v.grabToImage(r => r.saveToFile(name), Qt.size(240, 135));
            }
            if (now >= win.plan.end * 1000) Qt.quit();
        }
    }
}
