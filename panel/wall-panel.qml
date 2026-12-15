/*
    wall panel: a terminal-like sidebar on the left of the screen to change the
    picture and the settings of the living wallpaper. Opened and closed with
    `wall panel` (bound to a keyboard shortcut). Everything it does goes through the
    `wall` command, and the bottom line shows the command, so it can be typed too.

    Black and white; the only colours are the picture's own (its preview, its
    3 colours, and its first colour for the cursor) and the colours being chosen.
*/
import QtQuick
import QtQuick.Window
import org.kde.layershell as LayerShell
import org.kde.plasma.plasma5support as P5

Window {
    id: win
    width: 480
    visible: true
    color: "transparent"
    title: "wall panel"

    LayerShell.Window.scope: "wall-panel"
    LayerShell.Window.anchors: LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorTop | LayerShell.Window.AnchorBottom
    LayerShell.Window.layer: LayerShell.Window.LayerTop
    LayerShell.Window.exclusionZone: 0
    // tests (--test) must not take the keyboard away from the person at the computer
    LayerShell.Window.keyboardInteractivity: Qt.application.arguments.indexOf("--test") >= 0
        ? LayerShell.Window.KeyboardInteractivityNone : LayerShell.Window.KeyboardInteractivityExclusive

    // ---- look ----------------------------------------------------------------------
    readonly property string fontName: "CaskaydiaMono Nerd Font Mono"
    readonly property color white: "#f2f2f2"
    readonly property color grey: "#9a9a9a"
    readonly property color dim: "#555555"
    readonly property color accent: info.pal && info.pal.length ? "#" + info.pal[0] : white
    FontMetrics { id: fm; font.family: win.fontName; font.pixelSize: 14 }
    TextMetrics { id: tm; font.family: win.fontName; font.pixelSize: 14; text: "MMMMMMMMMMMMMMMMMMMM" }
    readonly property real adv: tm.advanceWidth / 20
    readonly property real lineH: Math.ceil(fm.height * 1.25)
    readonly property int cols: Math.floor((width - 28) / Math.max(1, adv))

    component Line: Text {
        font.family: win.fontName
        font.pixelSize: 14
        textFormat: Text.StyledText
        color: win.white
        height: win.lineH
        verticalAlignment: Text.AlignVCenter
    }

    // ---- running wall ------------------------------------------------------------------
    readonly property string wallBin: {
        const a = Qt.application.arguments;
        const i = a.indexOf("--");
        return i >= 0 && i + 1 < a.length ? a[i + 1] : "wall";
    }
    property var pending: ({})
    property int seq: 0
    property int busy: 0
    function quote(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    function run(args, done) {
        const cmd = [wallBin].concat(args).map(quote).join(" ") + " 2>&1 #" + (++seq);
        pending[cmd] = done || null;
        busy++;
        sh.connectSource(cmd);
    }
    P5.DataSource {
        id: sh
        engine: "executable"
        onNewData: (src, data) => {
            sh.disconnectSource(src);
            const done = win.pending[src];
            delete win.pending[src];
            win.busy = Math.max(0, win.busy - 1);
            const out = (data.stdout || "").trim();
            if (data["exit code"] !== 0 && out) win.say(out.split("\n").pop(), true);
            if (done) done(out, data["exit code"]);
        }
    }
    // what was run, shown at the bottom like a shell
    property string lastCmd: ""
    property string message: ""
    property bool messageBad: false
    function say(text, bad) { message = text; messageBad = !!bad; }
    function act(args, after) {
        lastCmd = "wall " + args.map(a => /[\s'"&?*]/.test(a) ? quote(a) : a).join(" ");
        message = "";
        run(args, (out, code) => {
            if (code === 0 && out) say(out.split("\n").pop(), false);
            refresh();
            if (after) after();
        });
    }

    // ---- state -----------------------------------------------------------------------
    property var info: ({})
    property real touched: 0           // last change by hand: a refresh does not undo it meanwhile
    function refresh() {
        run(["json"], (out, code) => {
            if (code !== 0) return;
            try {
                const s = JSON.parse(out);
                if (Date.now() - touched < 1500) return;
                const before = info.current;
                info = s;
                buildRows();
                if (s.current !== before && !picking) loadPreview(s.current);
            } catch (e) {}
        });
    }
    Timer { interval: 3000; repeat: true; running: true; onTriggered: win.refresh() }
    Component.onCompleted: { refresh(); slide.start(); }
    // for tests: --keys=jjl/bl replays keys, --shot=FILE saves the panel and closes it
    function arg(name) { const a = Qt.application.arguments.find(x => x.startsWith("--" + name + "=")); return a ? a.slice(name.length + 3) : ""; }
    property string replay: arg("keys").replace(/\\n/g, "\n").replace(/\\e/g, "\x1b")
    Timer {
        interval: 350; repeat: true
        running: win.rows.length > 0 && (win.replay.length > 0 || win.arg("shot") !== "")
        onTriggered: {
            if (win.replay.length) {
                const c = win.replay.charAt(0);
                win.replay = win.replay.slice(1);
                const k = c === "\n" ? Qt.Key_Return : c === "\x1b" ? Qt.Key_Escape : c === "/" ? Qt.Key_Slash : c === " " ? Qt.Key_Space
                        : /[a-z]/i.test(c) ? Qt.Key_A + c.toUpperCase().charCodeAt(0) - 65 : 0;
                win.press(k, c, c !== c.toLowerCase() ? Qt.ShiftModifier : 0);
                return;
            }
            running = false;
            panel.grabToImage(r => { r.saveToFile(win.arg("shot")); Qt.quit(); });
        }
    }

    property var preview: ({rows: [], name: ""})
    function loadPreview(name) {
        if (!name) return;
        // as many columns as fit across, at most 28 rows
        run(["preview", name, String(Math.floor((width - 28) / 4.9)), "28"], (out, code) => {
            if (code !== 0) return;
            try { preview = JSON.parse(out); } catch (e) {}
        });
    }

    // ---- the lines of the menu -------------------------------------------------------
    readonly property var everyChoices: ["1m", "2m", "5m", "10m", "15m", "30m", "1h", "2h", "6h", "12h", "1d"]
    readonly property var presets: ({
        synthwave: ["ff2bd6", "22d3ee", "7c3aed"], sunset: ["ff7a18", "ff3d6e", "8b2fc9"],
        ocean: ["00b4d8", "0077b6", "90e0ef"], forest: ["2d6a4f", "95d5b2", "d8f3dc"],
        fire: ["ffba08", "e85d04", "9d0208"], ice: ["e0fbfc", "98c1d9", "3d5a80"],
        neon: ["39ff14", "ff073a", "00e5ff"], gold: ["ffd166", "c0c0c0", "8d6e3f"]
    })
    function human(secs) {
        if (secs % 86400 === 0) return (secs / 86400) + "d";
        if (secs % 3600 === 0) return (secs / 3600) + "h";
        return Math.round(secs / 60) + "m";
    }
    property var rows: []
    function buildRows() {
        const s = info, r = [], t = s.test || {};
        // tests: on top while they run, and the slideshow waits
        if (t.on) {
            r.push({kind: "head", text: "tests"});
            r.push({kind: "wall", key: "testmode", label: "test mode", type: "bool", value: true});
            r.push({kind: "test", key: "testpic", label: "test picture"});
        }
        r.push({kind: "head", text: "picture"});
        if (t.on) {
            r.push({kind: "act", key: "paused", label: "slideshow", text: "waiting for the tests"});
        } else if (!s.on) {
            r.push({kind: "act", key: "start", label: "slideshow", text: "off · ⏎ start it"});
        } else {
            r.push({kind: "pic", key: "picture", label: "picture"});
            r.push({kind: "wall", key: "changing", label: "changing", type: "bool", value: !s.paused});
            r.push({kind: "wall", key: "every", label: "every", type: "choice", choices: everyChoices, value: human(s.every)});
            r.push({kind: "wall", key: "order", label: "order", type: "choice", choices: ["random", "name"], value: s.order});
            r.push({kind: "wall", key: "drawn", label: "drawn", type: "choice", choices: ["live", "still"], value: s.live ? "live" : "still"});
            if (s.live) r.push({kind: "wall", key: "random", label: "random mix", type: "bool", value: !!s.random});
            r.push({kind: "act", key: "shell", label: "terminal's logo", text: "⏎ show it here"});
        }
        for (const sec of (s.fx || [])) {
            r.push({kind: "head", text: sec.section.toLowerCase() + (s.live && !t.on ? "" : "  (in live mode)")});
            for (const it of sec.items) r.push(Object.assign({kind: "fx"}, it));
        }
        if (!t.on) {
            r.push({kind: "head", text: "tests"});
            r.push({kind: "wall", key: "testmode", label: "test mode", type: "bool", value: false});
            const base = f => String(f || "").split("/").pop();
            const folders = (t.folders || []).map(base);
            if (folders.length > 1)
                r.push({kind: "wall", key: "testfolder", label: "  folder", type: "choice", choices: folders, value: base(t.folder),
                        paths: t.folders});
            r.push({kind: "act", key: "testinfo", label: "", text: fit((t.count || 0) + " in " + String(t.folder || "").replace(/^\/home\/[^/]+/, "~"), cols - 21)});
        }
        const keep = list.currentIndex;
        rows = r;
        list.currentIndex = Math.min(Math.max(keep, 1), r.length - 1);
        if (rows[list.currentIndex] && rows[list.currentIndex].kind === "head") move(1);
    }

    // ---- drawing a line ----------------------------------------------------------------
    function esc(t) { return String(t).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/ /g, "&nbsp;"); }
    function span(t, c) { return "<font color=\"" + c + "\">" + esc(t) + "</font>"; }
    function fit(t, n) { t = String(t); return t.length > n ? t.slice(0, n - 1) + "…" : t; }
    function pad(t, n) { t = String(t); return t.length >= n ? t.slice(0, n) : t + " ".repeat(n - t.length); }
    function swatch(hex) { return span("██", hex.charAt(0) === "#" ? hex : "#" + hex); }
    function bar(v, lo, hi, n) {
        const k = Math.round((v - lo) / (hi - lo) * n);
        return span("[", dim) + span("#".repeat(k), white) + span("·".repeat(n - k), dim) + span("]", dim);
    }
    function cyclePal(src) {
        if (src === "picture") return picPal();
        if (src === "custom") {
            const v = {};
            for (const sec of info.fx || []) for (const it of sec.items) v[it.key] = it.value;
            return [v.Custom1, v.Custom2, v.Custom3].filter(x => x).map(x => x.replace("#", ""));
        }
        if (src === "tour") return [];
        return presets[src] || [];
    }
    // the picture's colours as the wallpaper uses them (main or spread)
    function picPal() {
        let kind = "main";
        for (const sec of info.fx || []) for (const it of sec.items) if (it.key === "Palette") kind = it.value;
        return (kind === "spread" && info.far && info.far.length ? info.far : info.pal) || [];
    }
    function valueText(r, sel) {
        if (r.kind === "test") {
            // the end of the name says the most (the size being tested)
            const t = info.test || {}, n = (t.index + 1) + "/" + t.count + "  ";
            const room = cols - 21 - n.length - 4, f = String(t.file || "");
            const name = f.length > room ? "…" + f.slice(f.length - room + 1) : f;
            return sel ? span("‹ ", accent) + span(n, grey) + span(name, white) + span(" ›", accent)
                       : span(n, grey) + span(name, white);
        }
        if (r.kind === "pic") {
            const n = info.current || "-";
            return sel ? span("‹ ", accent) + span(n, white) + span(" ›", accent) : span(n, white);
        }
        if (r.kind === "act") return span(r.text, sel ? white : grey);
        const v = r.value;
        switch (r.type) {
        case "bool": return span("[", dim) + (v ? span("x", accent) : span(" ", dim)) + span("]", dim);
        case "choice": {
            let t = sel ? span("‹ ", accent) + span(v, white) + span(" ›", accent) : span(v, white);
            if (r.key === "CycleSource") t += span("  ", dim) + cyclePal(v).map(swatch).join(span(" ", dim)) + (v === "tour" ? span("all of them", dim) : "");
            return t;
        }
        case "num": case "int": {
            const [lo, hi, step, unit] = r.range;
            if (r.key === "Columns" && v === 0) return bar(info.cols || 150, lo, hi, 10) + span(" auto (" + (info.cols || 150) + ", " + (info.format || "by format") + ")", white);
            const shown = r.type === "num" ? (step < 0.1 ? Number(v).toFixed(3).replace(/0+$/, "").replace(/\.$/, "") : Number(v).toFixed(1)) : String(v);
            return bar(v, lo, hi, 10) + span(" " + shown + unit, white);
        }
        case "color": return swatch(v) + span(" " + v, sel ? white : grey);
        }
        return span(String(v), white);
    }
    function lineText(r, sel) {
        if (r.kind === "head") {
            const t = " " + r.text + " ";
            return span("──", dim) + span(t, white) + span("─".repeat(Math.max(0, cols - t.length - 2)), dim);
        }
        const cursor = sel ? span("▌", accent) : span(" ", dim);
        const label = r.label.startsWith("  ") ? span(pad(r.label, 18), grey) : span(pad(r.label, 18), sel ? white : grey);
        return cursor + " " + label + " " + valueText(r, sel);
    }

    // ---- changing things -------------------------------------------------------------
    function step(r, d) {
        if (!r) return;
        if (r.kind === "pic") { act([d > 0 ? "next" : "prev"]); return; }
        if (r.kind === "test") { act(["test", d > 0 ? "next" : "prev"]); return; }
        if (r.kind === "act") return;
        let v = r.value;
        if (r.type === "bool") v = !v;
        else if (r.type === "choice") {
            const c = r.choices;
            let i = c.indexOf(v);
            if (i < 0) i = 0; else i = (i + d + c.length) % c.length;
            v = c[i];
        } else if (r.type === "num" || r.type === "int") {
            const [lo, hi, st] = r.range;
            if (r.key === "Columns" && v === 0) v = info.cols || 150;
            v = Math.min(hi, Math.max(lo, Math.round((v + d * st) / st) * st));
            v = r.type === "int" ? Math.round(v) : Number(v.toFixed(3));
        } else return;
        set(r, v);
    }
    function set(r, v) {
        r.value = v;
        touched = Date.now();
        rows = rows.slice();                 // redraw
        if (r.kind === "fx") {
            pendingFx[r.key] = {name: r.name, value: v, type: r.type};
            fxTimer.restart();
        } else if (r.key === "changing") act([v ? "resume" : "pause"]);
        else if (r.key === "every") act(["every", v]);
        else if (r.key === "order") act(["order", v]);
        else if (r.key === "drawn") act(["live", v === "live" ? "on" : "off"]);
        else if (r.key === "testmode") act(["test", v ? "on" : "off"]);
        else if (r.key === "testfolder") act(["test", "folder", r.paths[r.choices.indexOf(v)]]);
        else if (r.key === "random") act(["random", v ? "on" : "off"]);
    }
    // a key held down changes a value many times: send only the last one
    property var pendingFx: ({})
    Timer {
        id: fxTimer; interval: 180
        onTriggered: {
            for (const k in win.pendingFx) {
                const p = win.pendingFx[k];
                win.act(["fx", p.name, p.type === "bool" ? (p.value ? "on" : "off") : String(p.value)]);
            }
            win.pendingFx = {};
        }
    }
    function activate(r) {
        if (!r) return;
        if (r.kind === "pic") { openPicker(); return; }
        if (r.kind === "test") { step(r, 1); return; }
        if (r.key === "paused" || r.key === "testinfo") return;
        if (r.key === "start") { act(["on"]); return; }
        if (r.key === "shell") { act(["shell"]); return; }
        if (r.type === "bool" || r.type === "choice") { step(r, 1); return; }
        if (r.type === "color") { ask = {row: r, text: r.value.replace("#", "")}; return; }
    }
    function move(d) {
        let i = list.currentIndex;
        for (;;) {
            i += d;
            if (i < 0 || i >= rows.length) return;
            if (rows[i].kind !== "head") break;
        }
        list.currentIndex = i;
    }

    // ---- choosing a picture by name --------------------------------------------------
    property bool picking: false
    property string query: ""
    readonly property var matches: {
        const q = query.toLowerCase(), all = info.pictures || [];
        if (!q) return all;
        const starts = all.filter(n => n.toLowerCase().startsWith(q));
        return starts.concat(all.filter(n => !n.toLowerCase().startsWith(q) && n.toLowerCase().includes(q)));
    }
    function openPicker() {
        picking = true; query = "";
        const i = (info.pictures || []).indexOf(info.current);
        pickList.currentIndex = Math.max(0, i);
    }
    function closePicker() { picking = false; loadPreview(info.current); }
    onMatchesChanged: if (picking) pickList.currentIndex = 0
    Timer { id: pickPreview; interval: 220; onTriggered: if (win.picking && win.matches[pickList.currentIndex]) win.loadPreview(win.matches[pickList.currentIndex]) }

    // ---- typing a colour -----------------------------------------------------------
    property var ask: null

    // ---- keys ------------------------------------------------------------------------
    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: (e) => { e.accepted = win.press(e.key, e.text, e.modifiers); }
    }

    function press(k, t, mods) {
            if (ask) {
                if (k === Qt.Key_Escape) ask = null;
                else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
                    if (/^[0-9a-fA-F]{6}$/.test(ask.text)) set(ask.row, "#" + ask.text.toLowerCase());
                    else say("a colour is 6 hex digits, like ff2bd6", true);
                    ask = null;
                } else if (k === Qt.Key_Backspace) ask = {row: ask.row, text: ask.text.slice(0, -1)};
                else if (/^[0-9a-fA-F]$/.test(t) && ask.text.length < 6) ask = {row: ask.row, text: ask.text + t};
                return true;
            }
            if (picking) {
                if (k === Qt.Key_Escape) closePicker();
                else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
                    const n = matches[pickList.currentIndex];
                    if (n) act(["set", n]);
                    picking = false;
                } else if (k === Qt.Key_Down || (k === Qt.Key_N && mods & Qt.ControlModifier)) { pickList.incrementCurrentIndex(); pickPreview.restart(); }
                else if (k === Qt.Key_Up || (k === Qt.Key_P && mods & Qt.ControlModifier)) { pickList.decrementCurrentIndex(); pickPreview.restart(); }
                else if (k === Qt.Key_Backspace) { query = query.slice(0, -1); pickPreview.restart(); }
                else if (t && t >= " " && t.length === 1) { query += t; pickPreview.restart(); }
                return true;
            }
            const r = rows[list.currentIndex];
            if (k === Qt.Key_Escape || k === Qt.Key_Q) Qt.quit();
            else if (k === Qt.Key_Down || k === Qt.Key_J || k === Qt.Key_Tab) move(1);
            else if (k === Qt.Key_Up || k === Qt.Key_K || k === Qt.Key_Backtab) move(-1);
            else if (k === Qt.Key_Left || k === Qt.Key_H) step(r, -1);
            else if (k === Qt.Key_Right || k === Qt.Key_L) step(r, 1);
            else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) activate(r);
            else if (k === Qt.Key_R && info.random) act(["random", "now"]);
            else if (k === Qt.Key_N) act(info.test && info.test.on ? ["test", "next"] : ["next"]);
            else if (k === Qt.Key_P) act(info.test && info.test.on ? ["test", "prev"] : ["prev"]);
            else if (k === Qt.Key_Slash && !(info.test && info.test.on)) openPicker();
            else if (k === Qt.Key_G && !(mods & Qt.ShiftModifier)) { list.currentIndex = 0; move(1); }
            else if (k === Qt.Key_G) { list.currentIndex = rows.length; move(-1); }
            else return false;
            return true;

    }

    // ---- the panel -------------------------------------------------------------------
    Rectangle {
        id: panel
        width: parent.width
        height: parent.height
        color: "#000000"
        NumberAnimation on x { id: slide; from: -win.width; to: 0; duration: 140; easing.type: Easing.OutCubic; running: false }

        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: "#262626" }

        Column {
            id: top
            x: 14; y: 12
            width: parent.width - 28
            spacing: 0

            // title bar
            Line {
                readonly property string spin: "⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏".charAt(Math.floor(spinT.t) % 10)
                text: {
                    const left = "┌─[ wall ]";
                    const st = win.info.test && win.info.test.on ? "test " + (win.info.test.index + 1) + "/" + win.info.test.count
                             : win.info.on ? (win.info.live ? "live" : "still") + (win.info.paused ? " · paused" : " · " + win.human(win.info.every || 300)) : "off";
                    const right = "[ " + st + " ]─┐";
                    return win.span(left, win.dim) + win.span("─".repeat(Math.max(1, win.cols - left.length - right.length - 2)), win.dim)
                         + (win.busy ? win.span(spin + " ", win.accent) : win.span("  ", win.dim)) + win.span(right, win.dim);
                }
                Timer { id: spinT; property real t: 0; interval: 80; repeat: true; running: win.busy > 0; onTriggered: t++ }
            }
            Line {
                text: win.span("│ ", win.dim) + (win.info.test && win.info.test.on && !win.picking
                      ? win.span("test ", win.accent) + win.span(win.info.test.file, win.white)
                      : win.span(win.picking ? (win.matches[pickList.currentIndex] || "") : (win.info.current || "no picture"), win.white))
            }
            Item { width: 1; height: 6 }

            // the picture, small, in its own colours
            Line {
                visible: !!(win.info.test && win.info.test.on)
                text: win.span("│ ", win.dim) + win.span("the test picture is on your desktop, full size", win.grey)
            }
            Item {
                visible: !(win.info.test && win.info.test.on)
                width: parent.width
                height: visible ? Math.min(270, prevCol.implicitHeight) : 0
                clip: true
                Column {
                    id: prevCol
                    anchors.horizontalCenter: parent.horizontalCenter
                    Repeater {
                        model: win.preview.rows ? win.preview.rows.length : 0
                        Text {
                            font.family: win.fontName
                            font.pixelSize: 8
                            lineHeight: 0.95
                            textFormat: Text.StyledText
                            text: win.preview.rows[index].map(run => run[1] ? win.span(run[0], run[1]) : win.esc(run[0])).join("")
                        }
                    }
                }
            }
            Item { width: 1; height: 6 }
            Line {
                visible: !(win.info.test && win.info.test.on)
                text: {
                    const p = win.picking ? (win.preview.pal || []) : win.picPal();
                    return win.span("│ ", win.dim) + p.map(win.swatch).join(win.span(" ", win.dim)) + win.span("  " + p.join(" "), win.grey);
                }
            }
            Item { width: 1; height: 8 }
        }

        // settings
        ListView {
            id: list
            visible: !win.picking
            anchors { top: top.bottom; left: parent.left; right: parent.right; bottom: foot.top; leftMargin: 14; rightMargin: 14 }
            clip: true
            model: win.rows.length
            highlightMoveDuration: 0
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                required property int index
                width: ListView.view.width
                height: win.lineH
                color: index === list.currentIndex ? "#141414" : "transparent"
                Line {
                    anchors.fill: parent
                    text: win.rows[index] ? win.lineText(win.rows[index], index === list.currentIndex) : ""
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (m) => {
                        const r = win.rows[index];
                        if (!r || r.kind === "head") return;
                        if (list.currentIndex === index) {
                            if (m.button === Qt.RightButton) win.step(r, -1);
                            else if (r.type === "num" || r.type === "int" || r.kind === "pic") win.step(r, m.x > width * 0.6 ? 1 : -1);
                            else win.activate(r);
                        }
                        list.currentIndex = index;
                        keys.forceActiveFocus();
                    }
                }
            }
        }

        // picture chooser
        Column {
            visible: win.picking
            anchors { top: top.bottom; left: parent.left; right: parent.right; bottom: foot.top; leftMargin: 14; rightMargin: 14 }
            Line {
                text: win.span("pick> ", win.accent) + win.span(win.query, win.white) + win.span("█", win.white)
                      + win.span("   " + win.matches.length + "/" + (win.info.pictures || []).length, win.dim)
            }
            ListView {
                id: pickList
                width: parent.width
                height: parent.height - win.lineH
                clip: true
                model: win.matches.length
                highlightMoveDuration: 0
                delegate: Rectangle {
                    required property int index
                    width: ListView.view.width
                    height: win.lineH
                    color: index === pickList.currentIndex ? "#141414" : "transparent"
                    Line {
                        anchors.fill: parent
                        text: (index === pickList.currentIndex ? win.span("▌ ", win.accent) : win.span("  ", win.dim))
                              + win.span(win.matches[index] || "", index === pickList.currentIndex ? win.white : win.grey)
                              + (win.matches[index] === win.info.current ? win.span("  (on screen)", win.dim) : "")
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (pickList.currentIndex === index) { win.act(["set", win.matches[index]]); win.picking = false; }
                            else { pickList.currentIndex = index; pickPreview.restart(); }
                        }
                    }
                }
            }
        }

        // bottom: the command, its answer, the keys
        Column {
            id: foot
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 14; rightMargin: 14; bottomMargin: 10 }
            Line { text: win.span("─".repeat(win.cols), win.dim) }
            Line {
                text: win.ask ? win.span((win.ask.row.label.trim()) + "> #", win.accent) + win.span(win.ask.text, win.white) + win.span("█", win.white)
                              : win.span("$ ", win.accent) + win.span(win.lastCmd || "wall panel", win.grey)
            }
            Line {
                text: win.span(win.message || " ", win.messageBad ? win.accent : win.dim)
                elide: Text.ElideRight
                width: parent.width
            }
            Line {
                text: win.picking
                    ? win.span("type", win.white) + win.span(" filter   ", win.dim) + win.span("↑↓", win.white) + win.span(" move", win.dim)
                    : win.span("j/k", win.white) + win.span(" move   ", win.dim) + win.span("h/l", win.white) + win.span(" change   ", win.dim)
                      + win.span("⏎", win.white) + win.span(" toggle   ", win.dim) + win.span("/", win.white) + win.span(" pick", win.dim)
                      + (win.info.random ? win.span("   r", win.white) + win.span(" mix", win.dim) : "")
            }
            Line {
                text: win.picking
                    ? win.span("⏎", win.white) + win.span(" show it   ", win.dim) + win.span("esc", win.white) + win.span(" back", win.dim)
                    : win.span("n/p", win.white) + win.span(" next/previous picture   ", win.dim) + win.span("q", win.white) + win.span(" close", win.dim)
            }
        }
    }
}
