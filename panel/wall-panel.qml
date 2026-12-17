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
import QtCore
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
    // the keyboard on demand: the sidebar takes it when it opens or is clicked, and alt+tab
    // still goes to the other windows (it stays on screen beside them). Tests (--test)
    // never take the keyboard away from the person at the computer.
    LayerShell.Window.keyboardInteractivity: Qt.application.arguments.indexOf("--test") >= 0
        ? LayerShell.Window.KeyboardInteractivityNone : LayerShell.Window.KeyboardInteractivityOnDemand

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
        // WALL_WINDOW: what needs a terminal (inbox, compare, browse) opens one
        const cmd = "WALL_WINDOW=1 " + [wallBin].concat(args).map(quote).join(" ") + " 2>&1 #" + (++seq);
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
            if (data["exit code"] !== 0 && out) {
                win.lastError = {cmd: win.lastCmd || "", text: out};
                win.say(out.split("\n").pop(), true);
            }
            if (done) done(out, data["exit code"]);
        }
    }
    // what was run, shown at the bottom like a shell
    property string lastCmd: ""
    property string message: ""
    property bool messageBad: false
    function say(text, bad) { message = text; messageBad = !!bad; }
    // the last error, whole: e shows it over the terminal (e or esc: back)
    property var lastError: null
    property bool errorOpen: false
    // the same, as the short liv command (fish), so it can be typed in a few letters
    function livOf(args) {
        const a = args.slice(), w = a[0], q = x => /[\s'"&?*]/.test(x) ? quote(x) : x;
        const rest = from => a.slice(from).map(q).join(" ");
        const out = {
            next: "liv n", prev: "liv p", shell: "liv show", list: "liv list", name: "liv status",
            live: "liv live " + rest(1), fx: "liv set " + rest(1), undo: "liv undo", browse: "liv browse",
            inbox: "liv inbox", compare: "liv logo compare", on: "liv slideshow on", off: "liv slideshow off",
            pause: "liv slideshow pause", resume: "liv slideshow resume",
            every: "liv slideshow every " + rest(1), order: "liv slideshow order " + rest(1),
            set: "liv show " + rest(1), drop: "liv remove --desktop " + rest(1), test: "liv test " + rest(1),
            random: a[1] === "now" ? "liv r" : "liv mix " + rest(1),
            preset: "liv config " + ({check: "on", uncheck: "off"}[a[1]] || a[1]) + (a.length > 2 ? " " + rest(2) : ""),
            windows: a[1] === "show" ? "liv sw" : "liv hw"
        }[w];
        return (out || "liv " + a.map(q).join(" ")).trim();
    }
    function act(args, after) {
        lastCmd = livOf(args);
        message = ""; lastError = null; errorOpen = false;
        const was = info.preset_on;           // a configuration: the bottom names it, not only the command
        run(args, (out, code) => {
            // success: a short word only; details (a mix's effects, long notes) would overflow
            const line = (out || "").trim().split("\n").pop().replace(/^liv[\w ]*: /, "").replace(/\s+\(.*\)$/, "");
            if (code === 0 && line && !line.includes(" · ") && line.length <= cols - 30) say(line, false);
            if (code === 0 && args[0] === "preset" && args[1] !== "check")
                refresh(s => {
                    const name = args[1] === "uncheck" ? was : s.preset_on;
                    if (name) lastCmd = livOf(args) + " · " + name;
                });
            else refresh();
            if (after) after();
        });
    }

    // ---- state -----------------------------------------------------------------------
    property var info: ({})
    property real touched: 0           // last change by hand: a refresh does not undo it meanwhile
    function refresh(done) {                  // done(state): when the new state is read
        run(["json"], (out, code) => {
            if (code !== 0) return;
            try {
                const s = JSON.parse(out);
                if (done) done(s);
                if (Date.now() - touched < 1500 || picking) return;   // the picker's list holds still
                const before = info.current;
                info = s;
                buildRows();
                if (s.current !== before && !picking) loadPreview(s.current);
            } catch (e) {}
        });
    }
    Timer { interval: 3000; repeat: true; running: true; onTriggered: win.refresh() }
    Component.onCompleted: {
        refresh(); loadCommands();
        if (arg("current")) loadPreview(arg("current"));   // the picture at the same time as the rest
    }
    // the sidebar slides in once it is drawn: its lines and its picture (1.2 s at most),
    // so nothing moves after it appears
    property bool shown: false
    function showNow() { if (!shown) { shown = true; slide.start(); requestActivate(); } }
    readonly property bool ready: info.on !== undefined          // its data, and its picture if it has one
        && (!info.current || preview.name === info.current || !!(info.test && info.test.on))
    onReadyChanged: if (ready) showNow()
    Timer { id: openTimer; interval: 1200; running: true; onTriggered: win.showNow() }
    // closing: back out to the left, then quit, or (performance: in background) hide
    // and wait for the next opening, which then needs no start
    property bool hidden: false
    function close() { if (!slideOut.running && !hidden) slideOut.start(); }
    NumberAnimation {
        id: slideOut; target: panel; property: "x"; to: -win.width; duration: 160; easing.type: Easing.InCubic
        onFinished: {
            if (!prefs.background || testing) { Qt.quit(); return; }
            win.hidden = true; win.visible = false;
            win.picking = false; win.helping = 0; win.ask = null;
            keys.forceActiveFocus();
        }
    }
    // KDE gives the keyboard to a window when it appears, not when it asks for it later:
    // the sidebar disappears and comes back in the same instant (nothing reloads)
    function refocus() {
        visible = false;
        Qt.callLater(() => { visible = true; requestActivate(); keys.forceActiveFocus(); });
    }
    function reopen() {
        if (!hidden) return;
        hidden = false; shown = false;
        panel.x = -win.width;
        info = ({}); message = ""; lastCmd = "";
        visible = true;
        keys.forceActiveFocus();
        refresh(); openTimer.restart();               // slides in once drawn, as at the start
    }
    // `wall panel` asks by a request file: "toggle STAMP" or "go STAMP" (read and answered with
    // XMLHttpRequest, allowed by wall); rewriting it tells wall the request was seen
    readonly property string closeFile: arg("close-file")
    property string lastAsk: ""
    Timer {
        interval: win.hidden ? 60 : 120; repeat: true; running: win.closeFile !== ""
        onTriggered: {
            const x = new XMLHttpRequest();
            x.open("GET", "file://" + win.closeFile, false);
            try { x.send(); } catch (e) { return; }
            const t = x.responseText.trim();
            const go = t.startsWith("go ");
            if (!(go || t.startsWith("toggle ")) || t === win.lastAsk) return;
            win.lastAsk = t;
            const w = new XMLHttpRequest();
            w.open("PUT", "file://" + win.closeFile, false);
            try { w.send("done"); } catch (e) {}
            if (win.hidden) win.reopen();                     // waiting hidden: back on screen
            else if (go) { if (!win.active) win.refocus(); } // go: the keyboard back in it, never closes
            else win.close();                                 // toggle: always closes it
        }
    }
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
    property string previewWant: ""
    function loadPreview(name) {
        if (!name) return;
        previewWant = name;
        // as many columns as fit across, at most 28 rows
        run(["preview", name, String(Math.floor((width - 28) / 4.9)), "28"], (out, code) => {
            if (code !== 0 || name !== previewWant) return;     // one asked for since: skip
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
    // the living wallpaper's settings, by family (anything new and unlisted goes in extras)
    readonly property var groups: [
        {id: "transitions", title: "transitions", keys: ["Transition", "TransitionColour", "Speed"]},
        {id: "motion", title: "motion", keys: ["Columns", "Breathe", "BreatheMin", "BreatheMax", "BreathePeriod", "Drift", "DriftAmount", "DriftPeriod"]},
        {id: "characters", title: "characters", keys: ["DarkEdges", "Extend", "Shimmer", "ShimmerAmount", "Ripple", "RippleEvery", "Decay", "DecayEvery"]},
        {id: "light", title: "light", keys: ["Sweep", "SweepEvery", "ColourSweep", "Sunlight", "LightStrength", "LightFrom", "LightTo", "Crt", "CrtStrength", "NightDim"]},
        {id: "extras", title: "extras", keys: ["Cursor", "Dust", "DustThrough", "Fireflies", "FirefliesCount", "Trail", "TrailLength", "Pulse", "PulseStrength", "Lens", "LensSize"]},
        {id: "colours", title: "colours", keys: ["ColourMode", "Palette", "ColourByHour", "Cycle", "CycleSource", "CyclePeriod", "Custom1", "Custom2", "Custom3"]}
    ]
    readonly property var perfKeys: ["Fps", "PauseCovered", "BatteryFps"]
    // one section open at a time, remembered between openings (not in tests)
    readonly property bool testing: Qt.application.arguments.indexOf("--test") >= 0
    Settings { id: prefs; location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/wall-panel.conf"; property string open: "wallpaper"; property string fam: "transitions"; property string tv: "classic"; property bool background: false }
    readonly property var oldIds: ({picture: "wallpaper", configurations: "appearance", transitions: "effects", motion: "effects",
                                    characters: "effects", light: "effects", extras: "effects", colours: "effects",
                                    performance: "system", tests: "system"})
    property string openId: testing ? "wallpaper" : (oldIds[prefs.open] || prefs.open)
    // inside effects: one family open at a time
    property string famId: testing ? "transitions" : prefs.fam
    function toggleFam(id, how) {
        famId = how > 0 ? id : how < 0 ? (famId === id ? "" : famId) : (famId === id ? "" : id);
        if (!testing) prefs.fam = famId;
        buildRows();
        const i = rows.findIndex(x => x.kind === "fam" && x.id === id);
        if (i >= 0) list.currentIndex = i;
    }
    function toggle(id, how) {           // how: 1 open, -1 close, 0 switch
        openId = how > 0 ? id : how < 0 ? (openId === id ? "" : openId) : (openId === id ? "" : id);
        if (!testing) prefs.open = openId;
        buildRows();
        const i = rows.findIndex(x => x.kind === "head" && x.id === id);
        if (i >= 0) list.currentIndex = i;
    }
    function fxItems() {
        const all = {};
        for (const sec of info.fx || []) for (const it of sec.items) all[it.key] = it;
        return all;
    }
    function onNames(items, keys) {      // the effects that are on, by their names
        return keys.filter(k => items[k] && items[k].type === "bool" && items[k].value && !items[k].label.startsWith("  "))
                   .map(k => items[k].label.replace(/ \(.*\)$/, ""));
    }
    function summary(id) {
        const s = info, t = s.test || {}, v = fxItems(), val = k => v[k] ? v[k].value : undefined;
        switch (id) {
        case "tests": return t.on ? "on · " + (t.index + 1) + "/" + t.count : (t.count || 0) + " in " + String(t.folder || "").split("/").pop();
        case "wallpaper": return t.on ? "waiting for the tests" : !s.on ? "slideshow off" : (s.paused ? "paused" : "next in " + countdown()) + " · every " + human(s.every) + " · " + (s.live ? "live" : "still");
        case "appearance":
            if (!s.live) return "still pictures (drawn: live for more)";
            if (s.preset_on) return "kept: " + s.preset_on;
            return s.random ? "mix: " + (s.mood || "balanced") + (s.bw ? " · black & white" : "") : "your own settings";
        case "effects": {
            if (!s.live) return "drawn: live, in wallpaper";
            const on = [val("Transition")].concat(...groups.filter(g => g.id !== "transitions").map(g => onNames(v, g.keys)));
            return on.join(" · ");
        }
        case "system": return (s.live ? "wallpaper " + val("Fps") + " fps · " : "") + "sidebar " + (prefs.background ? "in background" : "quits")
                            + " · tests " + (t.on ? "on" : "off");
        case "help": return commands.length + " commands, to copy";
        case "actions": return s.inbox ? s.inbox + " phone picture" + (s.inbox > 1 ? "s" : "") + " to name" : "windows, inbox, compare, remove, undo";
        case "transitions": return val("Transition") + (val("TransitionColour") ? " · colour" : "") + " · " + Number(val("Speed")).toFixed(1) + "x";
        case "motion": return [val("Columns") === 0 ? (s.cols || "auto") + " columns" : val("Columns") + " columns"].concat(onNames(v, ["Breathe", "Drift"])).join(" · ");
        case "colours": return [val("ColourMode"), val("Palette")].concat(val("Cycle") ? ["cycling " + val("CycleSource")] : []).concat(val("ColourByHour") ? ["by hour"] : []).join(" · ");
        }
        const g = groups.find(x => x.id === id);
        const on = g ? onNames(v, g.keys) : [];
        return on.length ? on.join(" · ") : "off";
    }
    function head(r, id, title, force) {
        const open = force || openId === id;
        r.push({kind: "head", id: id, text: title, open: open, forced: !!force});
        return open;
    }
    // the countdown to the next picture, by the second
    property real now: Date.now()
    Timer { interval: 1000; repeat: true; running: !!win.info.next_at; onTriggered: win.now = Date.now() }
    function countdown() {
        if (!info.next_at) return "";
        const left = Math.max(0, Math.round(info.next_at - now / 1000));
        const h = Math.floor(left / 3600), m = Math.floor(left % 3600 / 60), sec = left % 60;
        const two = x => (x < 10 ? "0" : "") + x;
        return left === 0 ? "now" : h ? h + ":" + two(m) + ":" + two(sec) : m + ":" + two(sec);
    }
    property var rows: []
    // all: every section and family open, without showing it (the search reads it)
    function buildRows(all) {
        const s = info, r = [], t = s.test || {};
        // tests: on top and open while they run, and the slideshow waits
        if (t.on && head(r, "tests", "tests", true)) {
            r.push({kind: "wall", key: "testmode", label: "test mode", type: "bool", value: true});
            r.push({kind: "test", key: "testpic", label: "test picture"});
        }
        if (head(r, "wallpaper", "wallpaper", all)) {
            if (t.on) {
                r.push({kind: "act", key: "paused", label: "slideshow", text: "waiting for the tests"});
            } else if (!s.on) {
                r.push({kind: "act", key: "start", label: "slideshow", note: "off", text: "start it"});
            } else {
                r.push({kind: "pic", key: "picture", label: "picture"});
                r.push({kind: "wall", key: "changing", label: "changing", type: "bool", value: !s.paused});
                if (s.next_at) r.push({kind: "act", key: "nextin", label: "next in", text: ""});
                r.push({kind: "wall", key: "every", label: "every", type: "choice", choices: everyChoices, value: human(s.every)});
                r.push({kind: "wall", key: "order", label: "order", type: "choice", choices: ["random", "name"], value: s.order});
                r.push({kind: "wall", key: "drawn", label: "drawn", type: "choice", choices: ["live", "still"], value: s.live ? "live" : "still"});
                r.push({kind: "act", key: "shell", label: "terminal's logo", text: "the last one opened, on the desktop"});
            }
        }
        // how it looks overall: the mix, and the configurations that keep a look
        if (head(r, "appearance", "appearance", all)) {
            if (!s.live) r.push({kind: "sub", text: "drawn: live, in wallpaper, for a mix and configurations"});
            else {
                r.push({kind: "wall", key: "random", label: "mix each picture", type: "bool", value: !!s.random});
                if (s.random) {
                    r.push({kind: "act", key: "mixnow", label: "  another mix", text: "a new one now"});
                    r.push({kind: "wall", key: "mode", label: "  mode", type: "choice", choices: ["auto", "vivid", "balanced", "focus", "night"], value: s.mode || "auto", mood: s.mood});
                    r.push({kind: "wall", key: "bw", label: "  black & white", type: "bool", value: !!s.bw});
                }
                const ps = s.presets || [];
                r.push({kind: "group", label: "configurations", text: (ps.length ? ps.length + " saved" : "none saved") + (s.preset_on ? " · on: " + s.preset_on : "")});
                for (const p of ps)
                    r.push({kind: "preset", key: "preset:" + p.name, label: "  " + fit(p.name, 15), name: p.name, on: !!p.on, text: p.text});
                if (s.preset_random)                       // a random mix of everything, checked now
                    r.push({kind: "preset", key: "preset:random", label: "  " + s.preset_on, name: s.preset_on, random: true, on: true, text: s.preset_random});
                if (ps.length > 1)
                    r.push({kind: "act", key: "presetrandom", label: "  keep one of these", text: "by chance, for every picture"});
                r.push({kind: "act", key: "presetkeep", label: "  keep this mix", text: "the one on now, for every picture"});
                r.push({kind: "act", key: "presetsave", label: "  save as", text: "the settings on now…"});
            }
        }
        // every setting by hand, by family (one open at a time); fine settings only when
        // their effect is on, your colours only when cycling through them
        if (s.live && !t.on && head(r, "effects", "effects", all)) {
            const items = fxItems(), placed = {};
            const gs = groups.map(g => ({id: g.id, title: g.title, keys: g.keys.filter(k => items[k])}));
            for (const g of gs) for (const k of g.keys) placed[k] = true;
            for (const k of perfKeys) placed[k] = true;
            const rest = Object.keys(items).filter(k => !placed[k]);
            gs.find(g => g.id === "extras").keys.push(...rest);
            if (s.random && !s.preset_on) r.push({kind: "sub", text: "the mix is on: it redraws these at the next picture"});
            else if (s.preset_on) r.push({kind: "sub", text: s.preset_on + " is kept: changes here last until unchecked"});
            for (const g of gs) {
                const open = all || famId === g.id;
                r.push({kind: "fam", id: g.id, label: g.title, open: open});
                if (!open) continue;
                let parent = null;
                for (const k of g.keys) {
                    const it = items[k];
                    if (!it.label.startsWith("  ")) parent = it;
                    else if (parent && parent.type === "bool" && !parent.value) continue;
                    if (/^Custom/.test(k) && (items.CycleSource || {}).value !== "custom") continue;
                    r.push(Object.assign({kind: "fx", fam: g.id}, it, {label: it.label.replace(/ \(.*\)$/, "")}));
                }
            }
        } else if (!s.live && !t.on) {
            r.push({kind: "head", id: "", text: "effects", note: "drawn: live, in wallpaper"});
        }
        if (head(r, "actions", "actions", all)) {
            const n = s.inbox || 0;
            r.push({kind: "act", key: "hidewin", label: "hide windows", text: "only the picture stays"});
            r.push({kind: "act", key: "showwin", label: "show windows", text: "all of them again"});
            r.push({kind: "act", key: "inbox", label: "phone inbox", note: n ? n + " to name" : "", text: n ? "name them" : "fetch and name"});
            if (s.current) {
                r.push({kind: "act", key: "compare", label: "compare", text: "logo and wallpaper"});
                r.push({kind: "act", key: "browse", label: "browse", text: "the wallpapers"});
                r.push({kind: "act", key: "drop", label: "remove", text: "this wallpaper"});
            }
            r.push({kind: "act", key: "undo", label: "undo", text: "the last removal"});
        }
        // how it runs: the wallpaper's and the sidebar's performance, the test mode
        if (head(r, "system", "system", all)) {
            if (s.live) {
                const items = fxItems();
                const fps = Number(items.Fps ? items.Fps.value : 30), pause = items.PauseCovered && items.PauseCovered.value;
                r.push({kind: "group", label: "wallpaper", text: fps + " fps" + (pause ? " · pauses when covered" : "")});
                for (const k of perfKeys) if (items[k])
                    r.push(Object.assign({kind: "fx"}, items[k], {label: "  " + ({Fps: "frames/second", PauseCovered: "stop if covered", BatteryFps: "battery fps"}[k] || items[k].label.trim())}));
            }
            r.push(...sidebarRows());
            if (!t.on) {
                r.push({kind: "group", label: "tests", text: (t.count || 0) + " pictures in " + String(t.folder || "").split("/").pop()});
                r.push({kind: "wall", key: "testmode", label: "  test mode", type: "bool", value: false});
                const base = f => String(f || "").split("/").pop();
                const folders = (t.folders || []).map(base);
                if (folders.length > 1)
                    r.push({kind: "wall", key: "testfolder", label: "  folder", type: "choice", choices: folders, value: base(t.folder),
                            paths: t.folders});
            }
        }
        // every command of living-ascii, by group (⏎ copies one)
        if (commands.length && head(r, "help", "help", all)) {
            let g = null;
            for (const c of commands) {
                if (c.group !== g) {
                    if (g !== null) r.push({kind: "sub", text: ""});     // a blank line between groups
                    g = c.group;
                    r.push({kind: "sub", text: g});
                }
                r.push({kind: "cmd", key: "cmd:" + c.cmd, cmd: c.cmd, liv: c.liv, text: c.text});
            }
        }
        // an open section: a guide down its side, an end line under it
        const out = [];
        let inside = false;
        for (const x of r) {
            if (x.kind === "head") {
                if (inside) out.push({kind: "end"});
                inside = !!(x.id && x.open);
            } else if (inside) x.inside = true;
            out.push(x);
        }
        if (inside) out.push({kind: "end"});
        r.length = 0; r.push(...out);
        if (all) return r;
        const keep = list.currentIndex;
        rows = r;
        list.currentIndex = Math.min(Math.max(keep, 0), r.length - 1);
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
        if (r.kind === "preset") {
            const box = r.on ? span("[x] ", accent) : span("[ ] ", grey);
            return box + span(fit(r.text, cols - 21 - 4), sel ? white : grey);
        }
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
        if (r.key === "nextin") {
            const gone = 1 - Math.max(0, Math.min(1, (info.next_at - now / 1000) / Math.max(60, info.every)));
            return bar(gone, 0, 1, 10) + span(" " + countdown(), white) + (sel ? span("   › ", accent) + span("now", grey) : "");
        }
        if (r.kind === "act") {                        // an action: › in the picture's colour
            const note = r.note ? span(r.note + " · ", grey) : "";
            if (r.key === "paused" || r.key === "testinfo") return note + span(r.text, grey);
            return note + span("› ", accent) + span(r.text, sel ? white : grey);
        }
        const v = r.value;
        switch (r.type) {
        case "bool": return span("[", dim) + (v ? span("x", accent) : span(" ", dim)) + span("]", dim)
                          + (r.key === "bw" && v ? span("  with the " + (info.mood || "") + " mix", grey) : "")
                          + (r.key === "random" && v && kept() ? span("  paused: a configuration is kept", grey) : "");
        case "choice": {
            let t = sel ? span("‹ ", accent) + span(v, white) + span(" ›", accent) : span(v, white);
            if (r.key === "mode") t += span("  " + ({auto: "now: " + (r.mood || ""), vivid: "lots of change", balanced: "a bit of everything", focus: "quiet, for working", night: "slow and dim"})[v], grey);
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
            const cursor = sel ? span("▌", accent) : span(" ", dim);
            if (!r.id) return cursor + span("   " + pad(r.text, 17), dim) + span(r.note || "", dim);
            if (r.open) return cursor + span("▾ ", accent) + span(r.text + " ", white) + span("─".repeat(Math.max(0, cols - r.text.length - 4)), accent);
            return cursor + span("▸ ", sel ? accent : dim) + span(pad(r.text, 18), sel ? white : grey) + span(fit(summary(r.id), cols - 22), dim);
        }
        const guide = r.inside ? span("│ ", accent) : span("  ", dim);
        if (r.kind === "group")                        // a parent: its settings hang from it
            return span(" ", dim) + guide + span(pad(r.label, 17), white) + "&nbsp;" + span(r.text, grey);
        if (r.kind === "fam") {                        // a family of effects: opens in place
            const c = sel ? span("▌", accent) : span(" ", dim);
            if (r.open) return c + guide + span("▾ ", accent) + span(r.label + " ", white) + span("┄".repeat(Math.max(0, cols - r.label.length - 6)), dim);
            return c + guide + span("▸ ", sel ? accent : dim) + span(pad(r.label, 15), sel ? white : grey) + "&nbsp;" + span(fit(summary(r.id), cols - 22), dim);
        }
        if (r.kind === "end")                          // where an open section stops
            return span(" └" + "─".repeat(Math.max(0, cols - 2)), accent);
        if (r.kind === "sub")                          // a group of commands: a thin heading
            return span(" ", dim) + guide + (r.text ? span(r.text + " ", grey) + span("┄".repeat(Math.max(0, cols - r.text.length - 4)), dim) : "");
        if (r.kind === "cmd")
            return (sel ? span("▌", accent) : span(" ", dim)) + guide + span(pad(r.cmd, 19), sel ? white : grey)
                 + span(pad(r.liv, 10), r.liv ? accent : dim) + span(fit(r.text, cols - 32), sel ? grey : dim);
        const cursor = sel ? span("▌", accent) : span(" ", dim);
        // an option of an option (amount of shimmer...): a branch from the one above it
        let label;
        const ind = r.fam ? span("  ", dim) : "", w = r.fam ? 15 : 17;      // inside an open family: indented
        if (r.label.startsWith("  ")) {
            const i = rows.indexOf(r), next = rows[i + 1];
            const last = !next || !next.label || !next.label.startsWith("  ");
            label = ind + span(last ? "└ " : "├ ", accent) + span(pad(r.label.trim(), w - 2), sel ? white : grey);
        } else label = ind + span(pad(r.label, w), sel ? white : grey);
        return cursor + guide + label + "&nbsp;" + valueText(r, sel);
    }

    // ---- changing things -------------------------------------------------------------
    function step(r, d) {
        if (!r) return;
        if (r.kind === "head") { if (r.id && !r.forced) toggle(r.id, d); return; }
        if (r.kind === "fam") { toggleFam(r.id, d); return; }
        if (r.kind === "pic") { act([d > 0 ? "next" : "prev"]); return; }
        if (r.kind === "test") { act(["test", d > 0 ? "next" : "prev"]); return; }
        if (r.kind === "preset") { togglePreset(r); return; }
        if (r.kind === "act" || r.kind === "cmd" || r.kind === "sub" || r.kind === "end" || r.kind === "group") return;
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
    // performance: the sidebar stays in the background when closed (opens at once)
    function sidebarRows() {
        return [{kind: "group", label: "sidebar", text: prefs.background ? "stays in background" : "quits when closed"},
                {kind: "pref", key: "background", label: "  in background", type: "bool", value: prefs.background}];
    }
    function set(r, v) {
        if (r.kind === "pref") {
            prefs.background = v;
            buildRows();
            say(v ? "closed, the sidebar waits hidden: it opens at once" : "closed, the sidebar quits (it starts again each time)", false);
            return;
        }
        r.value = v;
        touched = Date.now();
        if (r.kind === "fx") { const it = fxItems()[r.key]; if (it) it.value = v; buildRows(); }
        else rows = rows.slice();            // redraw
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
        else if (r.key === "bw") act(["random", "bw", v ? "on" : "off"]);
        else if (r.key === "mode") { modePending = v; modeTimer.restart(); }
    }
    // the mode: sent once you stop on one (each change fades the wallpaper)
    property string modePending: ""
    Timer { id: modeTimer; interval: 700; onTriggered: win.act(["random", "mode", win.modePending]) }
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
        if (r.kind === "head") { if (r.id && !r.forced) toggle(r.id, 0); return; }
        if (r.kind === "fam") { toggleFam(r.id, 0); return; }
        if (r.kind === "pic") { openPicker(); return; }
        if (r.kind === "test") { step(r, 1); return; }
        if (r.kind === "preset") { togglePreset(r); return; }
        if (r.key === "presetrandom") { act(["preset", "random"]); return; }
        if (r.key === "presetkeep") { act(["preset", "keep"]); return; }
        if (r.kind === "cmd") {
            const t = r.liv ? "liv " + r.liv : r.cmd.replace(/ \[.*$/, "").replace(/\|.*$/, "");
            copy(t);
            lastCmd = t; say("copied: paste it in a terminal (ctrl+shift+v)", false);
            return;
        }
        if (r.kind === "sub" || r.kind === "end" || r.kind === "group") return;
        if (r.key === "presetsave") { ask = {row: r, text: "", mode: "name"}; return; }
        if (r.key === "paused" || r.key === "testinfo") return;
        if (r.key === "start") { act(["on"]); return; }
        if (r.key === "nextin") { act(["next"]); return; }
        if (r.key === "mixnow") { act(["random", "now"]); return; }
        if (r.key === "inbox" || r.key === "compare" || r.key === "browse" || r.key === "undo") { act([r.key]); return; }
        if (r.key === "hidewin" || r.key === "showwin") { act(["windows", r.key === "hidewin" ? "hide" : "show"]); return; }
        if (r.key === "shell") { act(["shell"]); return; }
        if (r.key === "drop") { askDrop(); return; }
        if (r.type === "bool" || r.type === "choice") { step(r, 1); return; }
        if (r.type === "color") { ask = {row: r, text: r.value.replace("#", "")}; return; }
    }
    // check: on now (the wallpaper fades to it), the others unchecked; uncheck: your settings back
    // a checked configuration keeps its look at every picture: the per-picture mix waits
    function kept() { return !!(info.preset_random || (info.presets || []).some(p => p.on)); }
    function togglePreset(r) {
        const on = !r.on;
        for (const x of rows) if (x.kind === "preset") x.on = false;
        r.on = on;
        touched = Date.now(); rows = rows.slice();
        act(on ? ["preset", "check", r.name] : ["preset", "uncheck"]);
    }
    function askDrop() { if (info.current) ask = {row: {name: info.current}, text: "", mode: "drop"}; }
    function keyHint() {
        const r = rows[list.currentIndex] || {}, k = (a, b) => span(a, white) + span(" " + b + "   ", dim);
        if (r.kind === "head") return r.id && !r.forced ? k("⏎", r.open ? "close" : "open") : "";
        if (r.kind === "fam") return k("⏎", r.open ? "close" : "open");
        if (r.kind === "cmd") return k("⏎", "copy " + (r.liv ? "liv " + r.liv : r.cmd.replace(/ \[.*$/, "").replace(/\|.*$/, "")));
        if (r.kind === "preset") return k("⏎", r.on ? "uncheck: back to before" : "check: put it on") + (r.random ? "" : k("x", "delete"));
        if (r.kind === "act") return k("⏎", "do it") + k("/", "find");
        if (r.type === "color") return k("⏎", "type it") + k("/", "find");
        return k("h/l", "change") + k("/", "find");
    }
    function move(d) {
        let i = list.currentIndex;
        for (;;) {
            i += d;
            if (i < 0 || i >= rows.length) return;
            if ((rows[i].kind !== "head" || rows[i].id) && rows[i].kind !== "sub" && rows[i].kind !== "end" && rows[i].kind !== "group") break;
        }
        list.currentIndex = i;
    }

    // ---- choosing a picture by name --------------------------------------------------
    property bool picking: false
    property string query: ""
    // / searches everything: the settings and actions first (where they are), then the
    // pictures. A setting found opens its section (and family) with the cursor on it.
    property var findIndex: []
    function makeFindIndex() {
        const out = [], titles = {};
        let sec = "", fam = "", parent = "";
        for (const r of buildRows(true)) {
            if (r.kind === "head") { sec = r.id; titles[sec] = r.text; fam = ""; if (r.id) out.push({name: r.text, where: "section", sec: sec, row: r}); continue; }
            if (r.kind === "fam") { fam = r.id; out.push({name: r.label, where: titles[sec], sec: sec, fam: fam, row: r}); continue; }
            if (r.kind === "end" || r.kind === "sub" || r.kind === "cmd" || !r.label) continue;
            const branch = r.label.startsWith("  ");
            const name = branch && parent && r.fam ? parent + " " + r.label.trim() : r.label.trim();   // shimmer amount
            if (!branch) parent = r.label.trim();
            out.push({name: name, where: titles[sec] + (r.fam ? " › " + r.fam : ""), sec: sec, fam: r.fam || "", row: r});
        }
        // the values of a choice too: "night" finds mode: night, "typein" the transition
        for (const x of out.slice())
            if (x.row.type === "choice" && x.row.key !== "every" && x.row.key !== "testfolder")
                for (const c of x.row.choices || []) out.push({name: x.name + ": " + c, where: x.where, sec: x.sec, fam: x.fam, row: x.row, value: c});
        for (const x of out) x.text = x.name + "  · " + x.where;
        findIndex = out;
    }
    readonly property var findHits: {
        const q = query.toLowerCase();
        if (!q) return [];
        const hit = findIndex.filter(x => x.name.toLowerCase().includes(q) || (!x.value && (x.row.key || "").toLowerCase().includes(q)));
        return hit.filter(x => x.name.toLowerCase().startsWith(q)).concat(hit.filter(x => !x.name.toLowerCase().startsWith(q)));
    }
    function found(n) { return findHits.find(x => x.text === n); }
    readonly property var matches: {
        const q = query.toLowerCase(), all = info.pictures || [];
        if (!q) return all;
        const starts = all.filter(n => n.toLowerCase().startsWith(q));
        return findHits.map(x => x.text).concat(starts, all.filter(n => !n.toLowerCase().startsWith(q) && n.toLowerCase().includes(q)));
    }
    function goTo(x) {
        picking = false; pickClosed = Date.now(); loadPreview(info.current);
        openId = x.sec; if (!testing) prefs.open = openId;
        if (x.fam) { famId = x.fam; if (!testing) prefs.fam = famId; }
        buildRows();
        const r = x.row, i = rows.findIndex(y => y.kind === r.kind && (r.kind === "head" ? y.id === r.id : r.kind === "fam" ? y.id === r.id
                                                 : r.key ? y.key === r.key : y.label === r.label));
        if (i >= 0) list.currentIndex = i;
    }
    property string pickedName: ""
    function openPicker() {
        pickedName = info.current || "";
        makeFindIndex();
        picking = true; query = "";
        const i = (info.pictures || []).indexOf(info.current);
        pickList.currentIndex = Math.max(0, i);
    }
    function closePicker() { picking = false; pickClosed = Date.now(); loadPreview(info.current); }
    function choose(n) {
        const x = found(n);
        if (x) { goTo(x); return; }
        picking = false;
        pickClosed = Date.now();
        if (n) act(["set", n]);
        const i = rows.findIndex(r => r.kind === "pic");        // the cursor on "picture"
        if (i >= 0) list.currentIndex = i;
    }
    onMatchesChanged: if (picking) { const i = matches.indexOf(pickedName); pickList.currentIndex = i >= 0 ? i : 0; }
    onQueryChanged: pickedName = ""
    Timer { id: pickPreview; interval: 220; onTriggered: if (win.picking && win.matches[pickList.currentIndex] && !win.found(win.matches[pickList.currentIndex])) win.loadPreview(win.matches[pickList.currentIndex]) }

    // the top bar's snake goes round while you are in the sidebar (a braille spinner)
    readonly property string snake: "⠏⠛⠹⢸⣰⣤⣆⡇"
    property int snakeAt: 0
    Timer { interval: 200; repeat: true; running: win.active && win.visible; onTriggered: win.snakeAt = (win.snakeAt + 1) % 8 }

    // ---- the TV ------------------------------------------------------------------------
    readonly property string tvShell: arg("tv-shell")
    readonly property string tvName: tvShell ? tvShell.split("/").pop() : "shell"
    readonly property bool tvTyping: tv.typing
    // the terminal's cursor only while you type in it
    function tvCursor() { if (tv.shellPid > 0) run(["panel", "cursor", String(tv.shellPid), tvTyping ? "show" : "hide"]); }
    onTvTypingChanged: tvCursor()
    Connections { target: tv; function onShellPidChanged() { win.tvCursor(); } }
    function enterTv() { tv.enter(); }
    // the TV's frame, remembered: classic, tv, retro (swipe, its dots, or < >)
    property string tvStyle: testing ? "classic" : prefs.tv === "crt" ? "retro" : prefs.tv
    function switchTv(d) {
        const all = ["classic", "tv", "retro"];
        tvStyle = all[(all.indexOf(tvStyle) + d + all.length) % all.length];
        if (!testing) prefs.tv = tvStyle;
    }
    // the question being asked (a name, a colour, sure?), shown in the TV's caption
    function askText() {
        if (!ask) return "";
        if (ask.mode === "name") return span("name> ", accent) + span(ask.text, white) + span("█", white);
        if (ask.mode === "delete") return span("delete " + ask.row.name + "? ", accent) + span("⏎ y", white) + span(" yes · other key: no", grey);
        if (ask.mode === "drop") return span("remove " + fit(ask.row.name, cols - 26) + "? ", accent) + span("⏎ y", white) + span(" yes · other key: no", grey);
        return span(ask.row.label.trim() + "> #", accent) + span(ask.text, white) + span("█", white);
    }

    // ---- typing a colour -----------------------------------------------------------
    property var ask: null
    // ---- ? : every key, and the liv letter that does the same in a terminal ----------
    property int helping: 0            // 1: the keys, 2: every command of living-ascii
    property var commands: []
    function loadCommands() {
        run(["commands", "--json"], (out, code) => {
            try { if (code === 0) { commands = JSON.parse(out); buildRows(); } } catch (e) {}
        });
    }
    function showCommands() { helping = 2; if (!commands.length) loadCommands(); }
    // ⏎ on a command: copied, to paste in a terminal (its liv letters when it has some)
    TextEdit { id: clip; visible: false }
    function copy(text) { clip.text = text; clip.selectAll(); clip.copy(); }
    // only keys that move or show: what does something is in the sections (⏎ on its line)
    readonly property var helpKeys: [
        ["j k  ↓ ↑", "move", ""], ["h l  ← →", "change the value", ""], ["⏎ space", "do it / open, close", ""],
        ["g G", "top / bottom", ""], ["/", "find a setting, action or picture", "liv show NAME"],
        ["x", "delete a configuration (y: sure)", "liv config delete"], ["e", "the last error, whole", ""],
        ["t", "type in the terminal (esc: back)", ""], ["v V", "the terminal's look", ""],
        ["?", "this list (again: every command)", "liv help"], ["q esc", "close", "liv"]
    ]

    // ---- keys ------------------------------------------------------------------------
    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: (e) => { e.accepted = win.press(e.key, e.text, e.modifiers, e.isAutoRepeat); }
    }

    // when the picker closed: the Enter (or click) that chose a picture, repeated or
    // pressed once more, must not fall on the settings underneath and change one
    property real pickClosed: 0
    function settling() { return Date.now() - pickClosed < 500; }
    function press(k, t, mods, repeat) {
            if (ask && ask.mode === "name") {                  // a name for a configuration
                if (k === Qt.Key_Escape) ask = null;
                else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
                    const n = ask.text.trim();
                    ask = null;
                    if (n) act(["preset", "save", n]);
                } else if (k === Qt.Key_Backspace) ask = {row: ask.row, text: ask.text.slice(0, -1), mode: "name"};
                else if (t && /^[^\x00-\x1f]$/.test(t) && ask.text.length < 24) ask = {row: ask.row, text: ask.text + t, mode: "name"};
                return true;
            }
            if (errorOpen) {                                   // the whole error: j k scroll, e esc q close
                if (k === Qt.Key_J || k === Qt.Key_Down) errFlick.contentY = Math.min(Math.max(0, errFlick.contentHeight - errFlick.height), errFlick.contentY + lineH * 3);
                else if (k === Qt.Key_K || k === Qt.Key_Up) errFlick.contentY = Math.max(0, errFlick.contentY - lineH * 3);
                else if (k === Qt.Key_E || k === Qt.Key_Escape || k === Qt.Key_Q) errorOpen = false;
                return true;
            }
            if (helping) {                                     // ? again: the commands; any other key: back
                if (t === "?" && helping === 1) showCommands(); else helping = 0;
                return true;
            }
            if (ask && ask.mode === "drop") {                  // d: remove this wallpaper, sure?
                if (t === "y" || t === "Y" || k === Qt.Key_Return || k === Qt.Key_Enter) act(["drop", ask.row.name]);
                else say("nothing removed", false);
                ask = null;
                return true;
            }
            if (ask && ask.mode === "delete") {                // x on a configuration: sure?
                if (t === "y" || t === "Y" || k === Qt.Key_Return || k === Qt.Key_Enter) act(["preset", "delete", ask.row.name]);
                else say("nothing deleted", false);
                ask = null;
                return true;
            }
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
                    if (!repeat) choose(matches[pickList.currentIndex]);
                } else if (k === Qt.Key_Down || (k === Qt.Key_N && mods & Qt.ControlModifier)) { pickList.incrementCurrentIndex(); pickPreview.restart(); }
                else if (k === Qt.Key_Up || (k === Qt.Key_P && mods & Qt.ControlModifier)) { pickList.decrementCurrentIndex(); pickPreview.restart(); }
                else if (k === Qt.Key_Backspace) { query = query.slice(0, -1); pickPreview.restart(); }
                else if (t && t >= " " && t.length === 1) { query += t; pickPreview.restart(); }
                return true;
            }
            const r = rows[list.currentIndex];
            const toggling = k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space;
            if (toggling && (repeat || settling())) return true;     // a held or stray Enter: nothing
            if (k === Qt.Key_Escape || k === Qt.Key_Q) close();
            else if (k === Qt.Key_Down || k === Qt.Key_J || k === Qt.Key_Tab) move(1);
            else if (k === Qt.Key_Up || k === Qt.Key_K || k === Qt.Key_Backtab) move(-1);
            else if (k === Qt.Key_Left || k === Qt.Key_H) step(r, -1);
            else if (k === Qt.Key_Right || k === Qt.Key_L) step(r, 1);
            else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) activate(r);
            else if (k === Qt.Key_X && rows[list.currentIndex] && rows[list.currentIndex].kind === "preset" && !rows[list.currentIndex].random)
                ask = {row: rows[list.currentIndex], text: "", mode: "delete"};
            else if (k === Qt.Key_Slash && !(info.test && info.test.on)) openPicker();
            else if (t === "?") helping = 1;
            else if (k === Qt.Key_T) enterTv();
            else if (t === "<" || t === ">") switchTv(t === ">" ? 1 : -1);
            else if (k === Qt.Key_V) switchTv(mods & Qt.ShiftModifier ? -1 : 1);
            else if (k === Qt.Key_E && lastError) errorOpen = true;
            else if (k === Qt.Key_G && !(mods & Qt.ShiftModifier)) { list.currentIndex = -1; move(1); }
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
        x: -win.width                                    // off screen until it is drawn
        NumberAnimation on x { id: slide; from: -win.width; to: 0; duration: 140; easing.type: Easing.OutCubic; running: false }

        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: "#262626" }

        Column {
            id: top
            x: 14; y: 12
            width: parent.width - 28
            spacing: 0

            // title bar
            Line {
                text: {
                    // are you in it: a braille snake after "wall", going round while the sidebar
                    // has the keyboard, stopped (grey) while another window has it
                    const left = "┌─[ wall ⠏ ]";
                    const inIt = win.active;
                    const cursor = win.span(win.snake.charAt(win.snakeAt), inIt ? win.accent : win.dim);
                    const st = win.info.test && win.info.test.on ? "test " + (win.info.test.index + 1) + "/" + win.info.test.count
                             : win.info.on ? (win.info.live ? "live" : "still") + (win.info.paused ? " · paused" : " · " + win.human(win.info.every || 300)) : "off";
                    const right = "[ " + st + " ]─┐";
                    return win.span("┌─[ ", inIt ? win.accent : win.dim) + win.span("wall ", inIt ? win.white : win.dim) + cursor + win.span(" ]", inIt ? win.accent : win.dim)
                         + win.span("─".repeat(Math.max(1, win.cols - left.length - right.length - 2)), win.dim)
                         + win.span("  ", win.dim) + win.span(right, win.dim);
                }
            }
            Line {
                text: win.span("│ ", win.dim) + (win.info.test && win.info.test.on && !win.picking
                      ? win.span("test ", win.accent) + win.span(win.info.test.file, win.white)
                      : win.span(win.picking && !win.found(win.matches[pickList.currentIndex] || "") ? (win.matches[pickList.currentIndex] || "") : (win.info.current || "no picture"), win.white))
            }
            Item { width: 1; height: 6 }

            // the picture, small, in its own colours
            Line {
                visible: !!(win.info.test && win.info.test.on)
                text: win.span("│ ", win.dim) + win.span("the test picture is on your desktop, full size", win.grey)
            }
            Item {
                visible: !(win.info.test && win.info.test.on) && !win.helping
                width: parent.width
                height: visible ? 250 : 0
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

        // ? : the keys
        Column {
            visible: win.helping === 1
            anchors { top: top.bottom; left: parent.left; right: parent.right; leftMargin: 14; rightMargin: 14 }
            Line { text: win.span("keys", win.white) + win.span("   (in a terminal: the liv letters)", win.dim) }
            Item { width: 1; height: 4 }
            Repeater {
                model: win.helpKeys.length
                Line {
                    required property int index
                    readonly property var h: win.helpKeys[index]
                    text: win.span(win.pad(h[0], 9), win.white) + win.span(win.pad(h[1], 27), win.grey) + win.span(h[2], win.dim)
                }
            }
            Item { width: 1; height: 4 }
            Line { text: win.span("?", win.white) + win.span(" again: every command   ", win.dim) + win.span("any other key", win.white) + win.span(": back", win.dim) }
        }

        // ? ? : every command of living-ascii, for the terminal
        Column {
            visible: win.helping === 2
            anchors { top: top.bottom; left: parent.left; right: parent.right; bottom: foot.top; leftMargin: 14; rightMargin: 14 }
            clip: true
            Line { text: win.span("commands", win.white) + win.span("   (in a terminal: liv help)", win.dim) }
            Repeater {
                model: win.commands.length
                Line {
                    required property int index
                    readonly property var c: win.commands[index]
                    readonly property bool first: index === 0 || win.commands[index - 1].group !== c.group
                    height: first ? win.lineH * 2 : win.lineH
                    verticalAlignment: Text.AlignBottom
                    text: (first ? win.span(c.group, win.grey) + "<br>" : "")
                          + win.span(win.pad(c.cmd, 19), win.white) + win.span(win.pad(c.liv, 10), win.accent)
                          + win.span(win.fit(c.text, win.cols - 29), win.dim)
                }
            }
            Line { visible: !win.commands.length; text: win.span("…", win.dim) }
        }

        // settings
        ListView {
            id: list
            visible: !win.picking && !win.helping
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
                    text: win.rows[index] ? (win.now, win.lineText(win.rows[index], index === list.currentIndex)) : ""
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (m) => {
                        const r = win.rows[index];
                        if (!r || win.settling()) return;           // the click that chose a picture
                        if (r.kind === "head") { list.currentIndex = index; win.activate(r); keys.forceActiveFocus(); return; }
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
                text: win.span("find> ", win.accent) + win.span(win.query, win.white) + win.span("█", win.white)
                      + win.span("   " + (win.findHits.length ? win.findHits.length + " settings · " : "")
                                 + (win.matches.length - win.findHits.length) + "/" + (win.info.pictures || []).length + " pictures", win.dim)
            }
            ListView {
                id: pickList
                width: parent.width
                onCurrentIndexChanged: if (win.picking && win.matches[currentIndex]) win.pickedName = win.matches[currentIndex]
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
                              + (win.found(win.matches[index] || "")
                                 ? win.span(win.pad(win.found(win.matches[index]).name, Math.max(22, win.found(win.matches[index]).name.length + 2)), win.accent) + win.span(win.found(win.matches[index]).where, win.dim)
                                 : win.span(win.matches[index] || "", index === pickList.currentIndex ? win.white : win.grey)
                                   + (win.matches[index] === win.info.current ? win.span("  (on screen)", win.dim) : ""))
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (pickList.currentIndex === index) win.choose(win.matches[index]);
                            else { pickList.currentIndex = index; pickPreview.restart(); }
                        }
                    }
                }
            }
        }

        // bottom: one line of keys, then the TV: a small terminal running your shell
        // (t or a click: type in it, esc: back to the menu). Its caption shows what the
        // menu just ran, as the short liv command, or what it answered.
        Column {
            id: foot
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 14; rightMargin: 14; bottomMargin: 12 }
            spacing: 6
            Line {
                visible: win.picking                         // only while picking: how to filter, how to go back
                text: win.picking
                    ? win.span("type", win.white) + win.span(" find   ", win.dim) + win.span("↑↓", win.white) + win.span(" move   ", win.dim)
                      + win.span("⏎", win.white) + win.span(" go   ", win.dim) + win.span("esc", win.white) + win.span(" back", win.dim)
                    : win.keyHint() + win.span("?", win.white) + win.span(" all keys", win.dim)
            }
            Item { width: 1; height: 4 }
            Line {                                           // the terminal's header, with its keys
                readonly property string keysText: win.tvTyping
                    ? win.span("esc", win.white) + win.span(" back to the menu", win.dim)
                    : win.span("v", win.white) + win.span(" look   ", win.dim) + win.span("t", win.white) + win.span(" type", win.dim)
                readonly property int keysLen: win.tvTyping ? 20 : 15
                text: win.span("terminal ", win.tvTyping ? win.accent : win.white)
                      + win.span("─".repeat(Math.max(1, win.cols - 9 - keysLen - 2)) + "  ", win.tvTyping ? win.accent : win.dim)
                      + keysText
            }
            Tv {                                             // the terminal: classic, tv or retro (v, swipe, dots)
                id: tv
                width: parent.width
                height: implicitHeight
                style: win.tvStyle
                accent: win.accent
                fontName: win.fontName
                shell: win.tvShell
                shellName: win.tvName
                dim: win.dim
                captionText: win.ask ? win.askText()
                    : win.lastError && win.messageBad ? win.span("✗ " + win.fit(win.message, win.cols - 34), win.accent) + win.span(" · ", win.dim) + win.span("e", win.white)
                    : win.message ? win.span(win.message, win.messageBad ? win.accent : win.grey)
                    : win.span("$ ", win.accent) + win.span(win.lastCmd || "liv", win.grey)
                onLeave: keys.forceActiveFocus()
                onSwitchStyle: (d) => win.switchTv(d)

                Rectangle {                                  // e: the whole error, over the terminal
                    visible: win.errorOpen && !!win.lastError
                    width: parent.width; height: tv.boxH
                    color: "#060606"
                    border.width: 1; border.color: win.accent
                    radius: 2
                    Column {
                        anchors { fill: parent; margins: 10 }
                        spacing: 6
                        Line {
                            text: win.span("✗ error", win.accent) + win.span("   $ " + (win.lastError ? win.lastError.cmd : ""), win.grey)
                        }
                        Flickable {
                            id: errFlick
                            width: parent.width; height: parent.height - 2 * win.lineH - 12
                            contentHeight: errText.implicitHeight
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            Text {
                                id: errText
                                width: errFlick.width
                                font.family: win.fontName; font.pixelSize: 12
                                color: win.white
                                wrapMode: Text.WrapAnywhere
                                text: win.lastError ? win.lastError.text : ""
                            }
                        }
                        Line {
                            text: win.span("j/k", win.white) + win.span(" scroll   ", win.dim) + win.span("e", win.white) + win.span(" or ", win.dim)
                                + win.span("esc", win.white) + win.span(" back", win.dim)
                        }
                    }
                }
            }
        }
    }
}
