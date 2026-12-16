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
            if (data["exit code"] !== 0 && out) win.say(out.split("\n").pop(), true);
            if (done) done(out, data["exit code"]);
        }
    }
    // what was run, shown at the bottom like a shell
    property string lastCmd: ""
    property string message: ""
    property bool messageBad: false
    function say(text, bad) { message = text; messageBad = !!bad; }
    // the same, as the short liv command (fish), so it can be typed in a few letters
    function livOf(args) {
        const a = args.slice(), w = a[0];
        const one = {next: "n", prev: "p", set: "s", shell: "sh", name: "w", list: "ls", every: "e", pause: "z",
                     resume: "g", live: "lv", fx: "f", drop: "d", undo: "u", browse: "bw", inbox: "i", compare: "c"};
        if (one[w]) a[0] = one[w];
        else if (w === "order") { a[0] = "o"; a[1] = {random: "r", name: "n"}[a[1]] || a[1]; }
        else if (w === "random") { a[0] = "r"; if (a[1] === "now") a.splice(1, 1); }
        else if (w === "preset") { a[0] = "pr"; a[1] = {save: "s", use: "u", check: "c", uncheck: "x", delete: "d"}[a[1]] || a[1]; }
        else if (w === "test") { a[0] = "t"; a[1] = {next: "n", prev: "p"}[a[1]] || a[1]; }
        return "liv " + a.map(x => /[\s'"&?*]/.test(x) ? quote(x) : x).join(" ");
    }
    function act(args, after) {
        lastCmd = livOf(args);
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
                if (Date.now() - touched < 1500 || picking) return;   // the picker's list holds still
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
        {id: "characters", title: "characters", keys: ["Shimmer", "ShimmerAmount", "Ripple", "RippleEvery", "Decay", "DecayEvery"]},
        {id: "light", title: "light", keys: ["Sweep", "SweepEvery", "ColourSweep", "Sunlight", "LightStrength", "LightFrom", "LightTo", "Crt", "CrtStrength", "NightDim"]},
        {id: "extras", title: "extras", keys: ["Cursor", "Dust", "Pulse", "PulseStrength", "Lens", "LensSize"]},
        {id: "colours", title: "colours", keys: ["ColourMode", "Palette", "ColourByHour", "Cycle", "CycleSource", "CyclePeriod", "Custom1", "Custom2", "Custom3"]},
        {id: "smoothness", title: "smoothness", keys: ["Fps", "PauseCovered", "BatteryFps"]}
    ]
    // one section open at a time, remembered between openings (not in tests)
    readonly property bool testing: Qt.application.arguments.indexOf("--test") >= 0
    Settings { id: prefs; location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/wall-panel.conf"; property string open: "picture" }
    property string openId: testing ? "picture" : prefs.open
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
        case "picture": return t.on ? "waiting for the tests" : !s.on ? "slideshow off" : (s.paused ? "paused" : "next in " + countdown()) + " · every " + human(s.every) + (s.random ? " · random mix" + (s.calm !== false && s.mood !== "day" ? " (" + s.mood + ")" : "") : "");
        case "actions": return s.inbox ? s.inbox + " phone picture" + (s.inbox > 1 ? "s" : "") + " to name" : "inbox, compare, remove, undo";
        case "configurations": {
            const ps = s.presets || [], n = ps.filter(p => p.next).length;
            return ps.length ? ps.length + " saved" + (n ? " · " + n + " [x]" : "") : "none saved";
        }
        case "transitions": return val("Transition") + (val("TransitionColour") ? " · colour" : "") + " · " + Number(val("Speed")).toFixed(1) + "x";
        case "motion": return [val("Columns") === 0 ? (s.cols || "auto") + " columns" : val("Columns") + " columns"].concat(onNames(v, ["Breathe", "Drift"])).join(" · ");
        case "colours": return [val("ColourMode"), val("Palette")].concat(val("Cycle") ? ["cycling " + val("CycleSource")] : []).concat(val("ColourByHour") ? ["by hour"] : []).join(" · ");
        case "smoothness": return val("Fps") + " fps" + (val("BatteryFps") ? " · battery " + val("BatteryFps") : "") + (val("PauseCovered") ? " · pauses" : "");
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
    function buildRows() {
        const s = info, r = [], t = s.test || {};
        // tests: on top and open while they run, and the slideshow waits
        if (t.on && head(r, "tests", "tests", true)) {
            r.push({kind: "wall", key: "testmode", label: "test mode", type: "bool", value: true});
            r.push({kind: "test", key: "testpic", label: "test picture"});
        }
        if (head(r, "picture", "picture")) {
            if (t.on) {
                r.push({kind: "act", key: "paused", label: "slideshow", text: "waiting for the tests"});
            } else if (!s.on) {
                r.push({kind: "act", key: "start", label: "slideshow", text: "off · ⏎ start it"});
            } else {
                r.push({kind: "pic", key: "picture", label: "picture"});
                r.push({kind: "wall", key: "changing", label: "changing", type: "bool", value: !s.paused});
                if (s.next_at) r.push({kind: "act", key: "nextin", label: "next in", text: ""});
                r.push({kind: "wall", key: "every", label: "every", type: "choice", choices: everyChoices, value: human(s.every)});
                r.push({kind: "wall", key: "order", label: "order", type: "choice", choices: ["random", "name"], value: s.order});
                r.push({kind: "wall", key: "drawn", label: "drawn", type: "choice", choices: ["live", "still"], value: s.live ? "live" : "still"});
                if (s.live) r.push({kind: "wall", key: "random", label: "random mix", type: "bool", value: !!s.random});
                if (s.live && s.random) r.push({kind: "wall", key: "calm", label: "  calmer at night", type: "bool", value: s.calm !== false, mood: s.mood});
                r.push({kind: "act", key: "shell", label: "terminal's logo", text: "⏎ show it here"});
            }
        }
        if (head(r, "actions", "actions")) {
            const n = s.inbox || 0;
            r.push({kind: "act", key: "inbox", label: "phone inbox", text: n ? n + " to name · ⏎ name them" : "⏎ fetch and name"});
            if (s.current) {
                r.push({kind: "act", key: "compare", label: "compare", text: "⏎ logo and wallpaper"});
                r.push({kind: "act", key: "browse", label: "browse", text: "⏎ the wallpapers"});
                r.push({kind: "act", key: "drop", label: "remove", text: "⏎ this wallpaper"});
            }
            r.push({kind: "act", key: "undo", label: "undo", text: "⏎ the last removal"});
        }
        if (s.live && head(r, "configurations", "configurations")) {
            for (const p of s.presets || [])
                r.push({kind: "preset", key: "preset:" + p.name, label: fit(p.name, 18), name: p.name, next: p.next, text: p.text});
            r.push({kind: "act", key: "presetsave", label: "", text: "⏎ save the current one as…"});
        }
        // the living wallpaper: only in live mode, by family; fine settings only when
        // their effect is on, your colours only when cycling through them
        if (s.live && !t.on) {
            const items = fxItems(), placed = {};
            const gs = groups.map(g => ({id: g.id, title: g.title, keys: g.keys.filter(k => items[k])}));
            for (const g of gs) for (const k of g.keys) placed[k] = true;
            const rest = Object.keys(items).filter(k => !placed[k]);
            gs.find(g => g.id === "extras").keys.push(...rest);
            for (const g of gs) {
                if (!head(r, g.id, g.title)) continue;
                let parent = null;
                for (const k of g.keys) {
                    const it = items[k];
                    if (!it.label.startsWith("  ")) parent = it;
                    else if (parent && parent.type === "bool" && !parent.value) continue;
                    if (/^Custom/.test(k) && (items.CycleSource || {}).value !== "custom") continue;
                    r.push(Object.assign({kind: "fx"}, it));
                }
            }
        } else if (!s.live) {
            r.push({kind: "head", id: "", text: "effects", note: "drawn: live, in picture"});
        }
        if (!t.on && head(r, "tests", "tests")) {
            r.push({kind: "wall", key: "testmode", label: "test mode", type: "bool", value: false});
            const base = f => String(f || "").split("/").pop();
            const folders = (t.folders || []).map(base);
            if (folders.length > 1)
                r.push({kind: "wall", key: "testfolder", label: "folder", type: "choice", choices: folders, value: base(t.folder),
                        paths: t.folders});
            r.push({kind: "act", key: "testinfo", label: "", text: fit((t.count || 0) + " in " + String(t.folder || "").replace(/^\/home\/[^/]+/, "~"), cols - 21)});
        }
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
            const box = r.next ? span("[x] ", accent) : span("[ ] ", grey);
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
            return bar(gone, 0, 1, 10) + span(" " + countdown(), white) + (sel ? span("   ⏎ now", grey) : "");
        }
        if (r.kind === "act") return span(r.text, sel ? white : grey);
        const v = r.value;
        switch (r.type) {
        case "bool": return span("[", dim) + (v ? span("x", accent) : span(" ", dim)) + span("]", dim)
                          + (r.key === "calm" && v && r.mood ? span("  now: " + r.mood, grey) : "");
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
            const cursor = sel ? span("▌", accent) : span(" ", dim);
            if (!r.id) return cursor + span("   " + pad(r.text, 17), dim) + span(r.note || "", dim);
            if (r.open) return cursor + span(" ▾ ", sel ? accent : grey) + span(r.text + " ", white) + span("─".repeat(Math.max(0, cols - r.text.length - 5)), dim);
            return cursor + span(" ▸ ", sel ? accent : dim) + span(pad(r.text, 17), sel ? white : grey) + span(fit(summary(r.id), cols - 22), dim);
        }
        const cursor = sel ? span("▌", accent) : span(" ", dim);
        const label = r.label.startsWith("  ") ? span(pad(r.label, 17), grey) : span(pad(r.label, 17), sel ? white : grey);
        return cursor + "&nbsp;&nbsp;" + label + "&nbsp;" + valueText(r, sel);
    }

    // ---- changing things -------------------------------------------------------------
    function step(r, d) {
        if (!r) return;
        if (r.kind === "head") { if (r.id && !r.forced) toggle(r.id, d); return; }
        if (r.kind === "pic") { act([d > 0 ? "next" : "prev"]); return; }
        if (r.kind === "test") { act(["test", d > 0 ? "next" : "prev"]); return; }
        if (r.kind === "preset") { r.next = !r.next; touched = Date.now(); rows = rows.slice(); act(["preset", r.next ? "check" : "uncheck", r.name]); return; }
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
        else if (r.key === "calm") act(["random", "calm", v ? "on" : "off"]);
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
        if (r.kind === "head") { if (r.id && !r.forced) toggle(r.id, 0); return; }
        if (r.kind === "pic") { openPicker(); return; }
        if (r.kind === "test") { step(r, 1); return; }
        if (r.kind === "preset") { act(["preset", "use", r.name]); return; }
        if (r.key === "presetsave") { ask = {row: r, text: "", mode: "name"}; return; }
        if (r.key === "paused" || r.key === "testinfo") return;
        if (r.key === "start") { act(["on"]); return; }
        if (r.key === "shell") { act(["shell"]); return; }
        if (r.key === "nextin") { act(["next"]); return; }
        if (r.key === "inbox" || r.key === "compare" || r.key === "browse" || r.key === "undo") { act([r.key]); return; }
        if (r.key === "drop") { askDrop(); return; }
        if (r.type === "bool" || r.type === "choice") { step(r, 1); return; }
        if (r.type === "color") { ask = {row: r, text: r.value.replace("#", "")}; return; }
    }
    function askDrop() { if (info.current) ask = {row: {name: info.current}, text: "", mode: "drop"}; }
    function keyHint() {
        const r = rows[list.currentIndex] || {}, k = (a, b) => span(a, white) + span(" " + b + "   ", dim);
        if (r.kind === "head") return r.id && !r.forced ? k("⏎", r.open ? "close" : "open") : "";
        if (r.kind === "preset") return k("⏎", "put on") + k("l", "[x] next") + k("x", "delete");
        if (r.kind === "act") return k("⏎", "do it") + k("/", "pick");
        if (r.type === "color") return k("⏎", "type it") + k("/", "pick");
        return k("h/l", "change") + k("/", "pick");
    }
    function move(d) {
        let i = list.currentIndex;
        for (;;) {
            i += d;
            if (i < 0 || i >= rows.length) return;
            if (rows[i].kind !== "head" || rows[i].id) break;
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
    property string pickedName: ""
    function openPicker() {
        pickedName = info.current || "";
        picking = true; query = "";
        const i = (info.pictures || []).indexOf(info.current);
        pickList.currentIndex = Math.max(0, i);
    }
    function closePicker() { picking = false; pickClosed = Date.now(); loadPreview(info.current); }
    function choose(n) {
        picking = false;
        pickClosed = Date.now();
        if (n) act(["set", n]);
        const i = rows.findIndex(r => r.kind === "pic");        // the cursor on "picture"
        if (i >= 0) list.currentIndex = i;
    }
    onMatchesChanged: if (picking) { const i = matches.indexOf(pickedName); pickList.currentIndex = i >= 0 ? i : 0; }
    onQueryChanged: pickedName = ""
    Timer { id: pickPreview; interval: 220; onTriggered: if (win.picking && win.matches[pickList.currentIndex]) win.loadPreview(win.matches[pickList.currentIndex]) }

    // ---- typing a colour -----------------------------------------------------------
    property var ask: null
    // ---- ? : every key, and the liv letter that does the same in a terminal ----------
    property bool helping: false
    readonly property var helpKeys: [
        ["j k  ↓ ↑", "move", ""], ["h l  ← →", "change the value", ""], ["⏎ space", "do it / open, close", ""],
        ["g G", "top / bottom", ""], ["/", "pick a picture by name", "liv s NAME"],
        ["n p", "next / previous picture", "liv n · liv p"], ["r", "a new random mix", "liv r"],
        ["x", "delete a configuration", "liv pr d NAME"], ["i", "phone inbox: name them", "liv i"],
        ["c", "logo beside its wallpaper", "liv c"], ["b", "browse the wallpapers", "liv bw"],
        ["d", "remove this wallpaper", "liv d"], ["u", "undo the last removal", "liv u"],
        ["?", "this list", "liv ?"], ["q esc", "close", "liv"]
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
            if (helping) { helping = false; return true; }    // any key closes the list of keys
            if (ask && ask.mode === "drop") {                  // d: remove this wallpaper, sure?
                if (t === "y" || t === "Y") act(["drop", ask.row.name]);
                ask = null;
                return true;
            }
            if (ask && ask.mode === "delete") {                // x on a configuration: sure?
                if (t === "y" || t === "Y") act(["preset", "delete", ask.row.name]);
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
            if (k === Qt.Key_Escape || k === Qt.Key_Q) Qt.quit();
            else if (k === Qt.Key_Down || k === Qt.Key_J || k === Qt.Key_Tab) move(1);
            else if (k === Qt.Key_Up || k === Qt.Key_K || k === Qt.Key_Backtab) move(-1);
            else if (k === Qt.Key_Left || k === Qt.Key_H) step(r, -1);
            else if (k === Qt.Key_Right || k === Qt.Key_L) step(r, 1);
            else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) activate(r);
            else if (k === Qt.Key_R && info.random) act(["random", "now"]);
            else if (k === Qt.Key_X && rows[list.currentIndex] && rows[list.currentIndex].kind === "preset")
                ask = {row: rows[list.currentIndex], text: "", mode: "delete"};
            else if (k === Qt.Key_N) act(info.test && info.test.on ? ["test", "next"] : ["next"]);
            else if (k === Qt.Key_P) act(info.test && info.test.on ? ["test", "prev"] : ["prev"]);
            else if (k === Qt.Key_Slash && !(info.test && info.test.on)) openPicker();
            else if (t === "?") helping = true;
            else if (k === Qt.Key_D && !(info.test && info.test.on)) askDrop();
            else if (k === Qt.Key_U) act(["undo"]);
            else if (k === Qt.Key_I) act(["inbox"]);
            else if (k === Qt.Key_C && info.current) act(["compare"]);
            else if (k === Qt.Key_B && info.current) act(["browse"]);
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

        // ? : the keys
        Column {
            visible: win.helping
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
            Line { text: win.span("any key: back", win.dim) }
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
                text: win.span("pick> ", win.accent) + win.span(win.query, win.white) + win.span("█", win.white)
                      + win.span("   " + win.matches.length + "/" + (win.info.pictures || []).length, win.dim)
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
                              + win.span(win.matches[index] || "", index === pickList.currentIndex ? win.white : win.grey)
                              + (win.matches[index] === win.info.current ? win.span("  (on screen)", win.dim) : "")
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

        // bottom: the command, its answer, the keys
        Column {
            id: foot
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 14; rightMargin: 14; bottomMargin: 10 }
            Line { text: win.span("─".repeat(win.cols), win.dim) }
            Line {
                text: !win.ask ? win.span("$ ", win.accent) + win.span(win.lastCmd || "liv", win.grey)
                    : win.ask.mode === "name" ? win.span("name> ", win.accent) + win.span(win.ask.text, win.white) + win.span("█", win.white)
                    : win.ask.mode === "delete" ? win.span("delete " + win.ask.row.name + "? ", win.accent) + win.span("y", win.white) + win.span(" / any key: no", win.grey)
                    : win.ask.mode === "drop" ? win.span("remove " + win.fit(win.ask.row.name, win.cols - 26) + "? ", win.accent) + win.span("y", win.white) + win.span(" / any key: no", win.grey)
                    : win.span((win.ask.row.label.trim()) + "> #", win.accent) + win.span(win.ask.text, win.white) + win.span("█", win.white)
            }
            Line {
                text: win.span(win.message || " ", win.messageBad ? win.accent : win.dim)
                elide: Text.ElideRight
                width: parent.width
            }
            Line {
                text: win.picking
                    ? win.span("type", win.white) + win.span(" filter   ", win.dim) + win.span("↑↓", win.white) + win.span(" move", win.dim)
                    : win.span("j/k", win.white) + win.span(" move   ", win.dim) + win.keyHint()
                      + (win.info.random ? win.span("r", win.white) + win.span(" mix", win.dim) : "")
            }
            Line {
                text: win.picking
                    ? win.span("⏎", win.white) + win.span(" show it   ", win.dim) + win.span("esc", win.white) + win.span(" back", win.dim)
                    : win.span("n/p", win.white) + win.span(" next/previous   ", win.dim) + win.span("?", win.white) + win.span(" all keys   ", win.dim) + win.span("q", win.white) + win.span(" close", win.dim)
            }
        }
    }
}
