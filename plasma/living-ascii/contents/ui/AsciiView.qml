/*
    The living ASCII wallpaper itself, without anything Plasma-specific (so it can be
    tested on its own). It receives the picture to show as JSON (written by `wall`,
    from the files of logo-wallpapers) and its settings as `cfg`.

    The characters are not stored anywhere: the shader (../shaders/ascii.frag) runs the
    converter of logo-convert on the photo for every frame, which is what makes the
    transitions, the resolution changes and the colour modes possible.
*/
import QtQuick

Item {
    id: view

    property var cfg: ({})
    property string pictureJson: ""
    // from the Plasma side: a maximized or fullscreen window hides the desktop, and
    // whether the computer runs on its battery
    property bool covered: false
    property bool onBattery: false

    // --- settings, with their defaults ---------------------------------------------
    function c(key, fallback) {
        const v = cfg ? cfg[key] : undefined;
        return v === undefined || v === null || v === "" ? fallback : v;
    }
    readonly property string transition: c("Transition", "morph")
    readonly property bool colourVersion: c("TransitionColour", false)
    readonly property real speed: Math.max(0.2, Number(c("Speed", 1)))
    readonly property int columns: Number(c("Columns", 0))
    readonly property bool breathe: c("Breathe", false)
    readonly property int breatheMin: Number(c("BreatheMin", 110))
    readonly property int breatheMax: Number(c("BreatheMax", 190))
    readonly property real breathePeriod: Math.max(2, Number(c("BreathePeriod", 12)))
    readonly property real shimmer: c("Shimmer", false) ? Number(c("ShimmerAmount", 0.03)) : 0
    readonly property bool sweep: c("Sweep", false)
    readonly property real sweepPeriod: Math.max(2, Number(c("SweepEvery", 8)))
    readonly property bool nightDim: c("NightDim", false)
    readonly property real drift: c("Drift", false) ? Number(c("DriftAmount", 0.08)) : 0
    readonly property real driftPeriod: Math.max(10, Number(c("DriftPeriod", 90)))
    readonly property bool cursorOn: c("Cursor", false)
    readonly property bool ripple: c("Ripple", false)
    readonly property real rippleEvery: Math.max(8, Number(c("RippleEvery", 45)))
    readonly property bool decay: c("Decay", false)
    readonly property real decayEvery: Math.max(10, Number(c("DecayEvery", 40)))
    readonly property real crt: c("Crt", false) ? Number(c("CrtStrength", 0.5)) : 0
    readonly property real light: c("Sunlight", false) ? Number(c("LightStrength", 0.5)) : 0
    readonly property real lightFrom: Number(c("LightFrom", 7))
    readonly property real lightTo: Number(c("LightTo", 19))
    readonly property real pulseAmount: c("Pulse", false) ? Number(c("PulseStrength", 0.6)) : 0
    readonly property bool lens: c("Lens", false)
    readonly property real lensSize: Number(c("LensSize", 160))
    readonly property bool dust: c("Dust", false)

    // --- music pulse: the level of the sound, from `wall audio` (127.0.0.1 only) -------
    // When it does not answer, needAudio() asks the Plasma side to start it.
    signal needAudio()
    property real level: 0
    property real bass: 0
    property real askedAudio: 0
    Timer {
        interval: 50; repeat: true; running: view.pulseAmount > 0 && !view.paused
        onRunningChanged: if (!running) { view.level = 0; view.bass = 0; }
        onTriggered: {
            const x = new XMLHttpRequest();
            x.onreadystatechange = () => {
                if (x.readyState !== XMLHttpRequest.DONE) return;
                const v = x.status === 200 ? x.responseText.split(" ").map(Number) : null;
                if (v && v.length === 2) { view.level = v[0]; view.bass = v[1]; return; }
                view.level = 0; view.bass = 0;
                if (Date.now() - view.askedAudio > 5000) { view.askedAudio = Date.now(); view.needAudio(); }
            };
            x.open("GET", "http://127.0.0.1:47833/");
            x.send();
        }
    }

    // --- mouse lens: where the pointer is over the desktop (-1: nowhere) ----------------
    property real lensX: -1
    property real lensY: -1
    // On the desktop the icons' layer (Folder View) lies over the wallpaper and takes the
    // hover itself, so the pointer is followed from the window's root item instead: a
    // HoverHandler there sees the pointer over everything, without taking anything away.
    Component { id: hoverMaker; HoverHandler { blocking: false } }
    property var hover: null
    readonly property Item hoverRoot: Window.window ? Window.window.contentItem : null
    onHoverRootChanged: if (hoverRoot && !hover) hover = hoverMaker.createObject(hoverRoot)
    readonly property bool hovering: lens && hover !== null && hover.hovered
    readonly property point lensPoint: hovering ? mapFromItem(null, hover.point.scenePosition.x, hover.point.scenePosition.y) : Qt.point(-1, -1)
    onLensPointChanged: { lensX = hovering ? lensPoint.x : -1; lensY = hovering ? lensPoint.y : -1; }
    onHoveringChanged: if (!hovering) { lensX = -1; lensY = -1; }
    // the ramp's places of the dust characters
    readonly property var dustIdx: [Math.max(1, ramp.indexOf(".")), Math.max(1, ramp.indexOf("'")), Math.max(1, ramp.indexOf("*"))]

    // where the sun is: from the left at LightFrom to the right at LightTo, highest at
    // the middle of the day, gone at night (worked out once a minute)
    property real hourNow: 0
    Timer {
        interval: 60000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: { const d = new Date(); view.hourNow = d.getHours() + d.getMinutes() / 60; }
    }
    readonly property real dayFrac: (hourNow - lightFrom) / Math.max(1, lightTo - lightFrom)
    readonly property real lightUp: dayFrac <= 0 || dayFrac >= 1 ? 0 : Math.sqrt(Math.sin(Math.PI * dayFrac))
    readonly property real lightX: -0.3 + 1.6 * dayFrac
    readonly property real lightY: 0.65 - 0.75 * lightUp
    readonly property string colourMode: c("ColourByHour", false) ? hourMode : c("ColourMode", "original")
    readonly property bool cycle: c("Cycle", true)
    readonly property string cycleSource: c("CycleSource", "picture")
    readonly property real cyclePeriod: Math.max(0.5, Number(c("CyclePeriod", 2.5)))
    readonly property bool colourSweep: c("ColourSweep", false)
    readonly property int fps: Math.max(5, Math.min(60, Number(c("Fps", 30))))
    readonly property bool pauseCovered: c("PauseCovered", true)
    readonly property int batteryFps: Number(c("BatteryFps", 10))
    // the frames really drawn: none while hidden, fewer on battery
    readonly property bool paused: covered && pauseCovered
    readonly property int frameRate: onBattery && batteryFps > 0 ? Math.min(fps, batteryFps) : fps

    readonly property var modes: ({original: 0, palette: 1, mono: 2, duo: 3, white: 4, boosted: 5})
    readonly property var presets: ({
        synthwave: ["ff2bd6", "22d3ee", "7c3aed"], sunset: ["ff7a18", "ff3d6e", "8b2fc9"],
        ocean: ["00b4d8", "0077b6", "90e0ef"], forest: ["2d6a4f", "95d5b2", "d8f3dc"],
        fire: ["ffba08", "e85d04", "9d0208"], ice: ["e0fbfc", "98c1d9", "3d5a80"],
        neon: ["39ff14", "ff073a", "00e5ff"], gold: ["ffd166", "c0c0c0", "8d6e3f"]
    })

    // --- a change of configuration: down, the new settings arrive while dark, back up --
    // (wall writes Veil, waits, then writes the settings)
    property real veil: 1
    opacity: veil
    readonly property string veilStamp: String(c("Veil", ""))
    property bool veilReady: false
    onVeilStampChanged: if (veilReady) veilAnim.restart()
    SequentialAnimation {
        id: veilAnim
        NumberAnimation { target: view; property: "veil"; to: 0; duration: 420; easing.type: Easing.InQuad }
        PauseAnimation { duration: 450 }
        NumberAnimation { target: view; property: "veil"; to: 1; duration: 900; easing.type: Easing.OutCubic }
    }

    // --- the clock -------------------------------------------------------------------
    property real t: 0
    readonly property real t0: Date.now()
    property real hour: new Date().getHours() + new Date().getMinutes() / 60
    // an animated GIF: which frame of its grid is shown now, by its own delays
    function frameOf(p) {
        if (!p || !p.frames || !p.frames.dur || p.frames.dur.length < 2) return Qt.vector4d(1, 1, 0, 0);
        const f = p.frames;
        if (!f.ends) { let sum = 0; f.ends = f.dur.map(x => sum += x); }
        const total = f.ends[f.ends.length - 1], at = t % total;
        let lo = 0, hi = f.ends.length - 1;
        while (lo < hi) { const mid = (lo + hi) >> 1; if (f.ends[mid] > at) hi = mid; else lo = mid + 1; }
        return Qt.vector4d(f.grid[0], f.grid[1], lo % f.grid[0], Math.floor(lo / f.grid[0]));
    }
    readonly property bool animated: !!(picA && picA.frames) || (trans > 0 && !!picB && !!picB.frames)
    readonly property bool moving: animated || cycle || shimmer > 0 || sweep || colourSweep || breathe || drift > 0 || ripple || decay || crt > 0 || pulseAmount > 0 || dust || (lens && lensX >= 0)
                                   || transAnim.running || glideAnim.running || (cycleSource === "tour" && cycle)
    Timer {
        interval: 1000 / view.frameRate; repeat: true
        running: view.moving && view.visible && !view.paused
        onTriggered: view.t = ((Date.now() - view.t0) / 1000) % 3600
    }
    Timer {
        interval: 60000; repeat: true; running: true
        onTriggered: { const d = new Date(); view.hour = d.getHours() + d.getMinutes() / 60; }
    }
    readonly property string hourMode: hour >= 7 && hour < 18 ? "original"
        : (hour >= 18 && hour < 21) || (hour >= 5 && hour < 7) ? "duo" : "mono"
    readonly property real dim: {
        if (!nightDim && !c("ColourByHour", false)) return 1;
        const h = hour;
        if (h >= 8 && h < 19) return 1;
        if (h >= 22 || h < 5) return 0.45;
        if (h >= 19) return 1 - 0.55 * (h - 19) / 3;
        if (h < 8) return 0.45 + 0.55 * (h - 5) / 3;
        return 1;
    }

    // --- the two pictures: the one on screen (front) and the one coming ---------------
    property var pics: [null, null]
    property int front: 0
    property var waiting: null
    readonly property var picA: pics[front]
    readonly property var picB: pics[1 - front]
    function imageOf(i) { return i === 0 ? img0 : img1; }

    Image { id: img0; visible: false; asynchronous: true; cache: false; smooth: false; onStatusChanged: view.loaded() }
    Image { id: img1; visible: false; asynchronous: true; cache: false; smooth: false; onStatusChanged: view.loaded() }

    onPictureJsonChanged: receive()
    Component.onCompleted: { shownSettings = JSON.stringify(colourSettings); receive(); Qt.callLater(() => view.veilReady = true); }

    function receive() {
        let p;
        try { p = JSON.parse(pictureJson); } catch (e) { return; }
        if (!p || !p.name) return;
        if (transAnim.running) { transAnim.stop(); finish(); }
        if (picA && picA.name === p.name) {                // same picture, redrawn
            pics = front === 0 ? [p, pics[1]] : [pics[0], p];
            return;
        }
        const slot = picA ? 1 - front : front;
        waiting = {slot: slot, pic: p};
        const img = imageOf(slot), url = p.photo || "";
        if (img.source.toString() === url && (img.status === Image.Ready || url === "")) loaded();
        else img.source = url;
        if (url === "") loaded();
    }

    function loaded() {
        if (!waiting) return;
        const img = imageOf(waiting.slot);
        if (waiting.pic.photo && img.status !== Image.Ready && img.status !== Image.Error) return;
        const w = waiting; waiting = null;
        const p = w.pic;
        if (p.photo && img.status === Image.Error) p.photo = "";   // show the PNG instead
        pics = w.slot === 0 ? [p, pics[1]] : [pics[0], p];
        if (w.slot === front) return;                       // first picture: no transition
        start();
    }

    // --- transitions -----------------------------------------------------------------
    property int trans: 0          // 0 none, 1 morph, 2 type-in, 3 focus, 4 fade
    property real prog: 0
    function start() {
        let kind = ({morph: 1, typein: 2, focus: 3, fade: 4, cut: 0})[transition];
        if (kind === undefined) kind = 1;
        if (!picA || !picA.photo || !picB || !picB.photo) kind = kind === 0 ? 0 : 4;
        if (kind === 0) { finish(); return; }
        trans = kind;
        prog = 0;
        const base = {1: 1800, 2: 2400, 3: 2800, 4: 900}[kind] * (colourVersion && kind !== 4 ? 1.4 : 1);
        transAnim.duration = base / speed;
        transAnim.restart();
    }
    function finish() { front = 1 - front; trans = 0; prog = 0; }
    NumberAnimation { id: transAnim; target: view; property: "prog"; from: 0; to: 1; onFinished: view.finish() }

    // --- where the pictures go, and with how many columns ------------------------------
    FontMetrics { id: fm; font.family: view.picA ? view.picA.font : "monospace"; font.pixelSize: 64 }
    readonly property real adv: fm.advanceWidth("M")
    readonly property real lineH: fm.lineSpacing
    readonly property string ramp: picA && picA.ramp ? picA.ramp : " .'`^\",:;Il!i><~+_-?][}{1)(|\\/tfjrxnuvczXYUJCLQ0OZmwqpdbkhao*#MW&8%B@$"

    // where the PNG wallpaper has its text, scaled to this screen as the PNG would be
    function areaOf(p) {
        if (!p || !p.area) return Qt.vector4d(0, 0, 1, 1);
        const k = Math.min(width / p.size[0], height / p.size[1]);
        const ox = (width - p.size[0] * k) / 2, oy = (height - p.size[1] * k) / 2;
        return Qt.vector4d(ox + p.area[0] * k, oy + p.area[1] * k, p.area[2] * k, p.area[3] * k);
    }
    function dimsOf(p, cols) {
        if (!p || !p.photo) return Qt.vector4d(1, 1, 1, 1);
        const n = Math.max(1, Math.round(cols));
        const rows = n === p.cols ? p.rows : Math.max(1, Math.round(n * p.ratio / 2));
        return Qt.vector4d(p.bw, p.bh, n, rows);
    }
    function mixArea(a, b, k) { return Qt.vector4d(a.x + (b.x - a.x) * k, a.y + (b.y - a.y) * k, a.z + (b.z - a.z) * k, a.w + (b.w - a.w) * k); }
    function ease(x) { return x * x * (3 - 2 * x); }

    // columns of the picture on screen when no transition changes them
    function restingCols(p) {
        if (!p) return 150;
        if (breathe) return breatheMin + (breatheMax - breatheMin) * (0.5 - 0.5 * Math.cos(2 * Math.PI * t / breathePeriod));
        const base = columns > 0 ? columns : p.cols;
        return pulseAmount > 0 ? base * (1 - 0.05 * pulseAmount * bass) : base;   // breathes with the bass
    }
    readonly property real focusCols: prog < 0.5 ? restingCols(picA) + (7 - restingCols(picA)) * ease(prog * 2)
                                                 : 7 + (restingCols(picB) - 7) * ease(prog * 2 - 1)
    readonly property var areaA: trans === 3 ? mixArea(areaOf(picA), areaOf(picB), ease(Math.min(1, Math.max(0, (prog - 0.3) / 0.4)))) : areaOf(picA)
    readonly property var areaB: trans === 3 ? areaA : areaOf(picB)

    // --- colours -----------------------------------------------------------------------
    function col(hex) { return Qt.color("#" + hex); }
    function mixColour(a, b, f) { return Qt.rgba(a.r + (b.r - a.r) * f, a.g + (b.g - a.g) * f, a.b + (b.b - a.b) * f, 1); }
    // the picture's 3 colours: its main ones, or the 3 farthest apart (Palette: spread)
    function picPal(p, kind) { return p ? (kind === "spread" && p.far && p.far.length === 3 ? p.far : p.pal) : null; }
    function palOf(p, i, kind) { const q = picPal(p, kind === undefined ? colourSettings.palette : kind); return q ? col(q[i]) : Qt.color("white"); }
    // the 3 colours a picture cycles through: its own, or the same chosen ones for all
    function cyclePalFor(p, s) {
        if (s.source === "custom") return s.custom.map(x => Qt.color(x));
        if (s.source === "tour") {
            // each palette holds, then its colours glide into the next palette's over the
            // last 30 % of its turn (no jump from one palette to the next)
            const keys = Object.keys(presets), pos = t / (cyclePeriod * 3), i = Math.floor(pos);
            const f = ease(Math.max(0, (pos - i - 0.7) / 0.3));
            const a = presets[keys[i % keys.length]], b = presets[keys[(i + 1) % keys.length]];
            return a.map((x, j) => mixColour(col(x), col(b[j]), f));
        }
        if (presets[s.source]) return presets[s.source].map(col);
        const q = picPal(p, s.palette);
        return q ? q.map(col) : [Qt.color("white"), Qt.color("white"), Qt.color("white")];
    }
    readonly property var colourSettings: ({
        mode: modes[colourMode] !== undefined ? modes[colourMode] : 0, cycle: cycle, source: cycleSource,
        palette: String(c("Palette", "main")),
        custom: [String(c("Custom1", "#ff2bd6")), String(c("Custom2", "#22d3ee")), String(c("Custom3", "#ffd166"))]
    })
    readonly property var cycA: cyclePalFor(picA, colourSettings)
    readonly property var cycB: cyclePalFor(picB, colourSettings)

    // a change of colours (mode, cycling, palette) glides from the old ones to the new
    property var shownSettings: null
    property var oldSettings: colourSettings
    property real glide: 1
    onColourSettingsChanged: {
        const now = JSON.stringify(colourSettings);
        if (shownSettings !== null && shownSettings !== now) {
            oldSettings = glide < 1 ? oldSettings : JSON.parse(shownSettings);
            glideAnim.restart();
        }
        shownSettings = now;
    }
    NumberAnimation { id: glideAnim; target: view; property: "glide"; from: 0; to: 1; duration: 700; easing.type: Easing.InOutQuad }
    readonly property var oldA: cyclePalFor(picA, oldSettings)
    readonly property var oldB: cyclePalFor(picB, oldSettings)

    // --- the glyph atlas: every character of the ramp, in the wallpaper's font --------
    Item {
        id: atlasRow
        width: view.ramp.length * view.adv
        height: view.lineH
        Repeater {
            model: view.ramp.length
            Text {
                x: index * view.adv
                width: view.adv; height: view.lineH
                text: view.ramp.charAt(index)
                textFormat: Text.PlainText
                color: "white"
                font.family: fm.font.family
                font.pixelSize: 64
            }
        }
    }
    ShaderEffectSource { id: atlasTex; sourceItem: atlasRow; hideSource: true; mipmap: true; smooth: true }

    // --- the picture ----------------------------------------------------------------
    Rectangle { anchors.fill: parent; color: "black" }

    ShaderEffect {
        id: fx
        anchors.fill: parent
        visible: !!view.picA && !!view.picA.photo || (view.trans > 0 && !!view.picB && !!view.picB.photo)
        fragmentShader: Qt.resolvedUrl("../shaders/ascii.frag.qsb")

        property variant atlas: atlasTex
        property variant photoA: view.imageOf(view.front)
        property variant photoB: view.imageOf(1 - view.front)
        property vector2d viewSize: Qt.vector2d(width, height)
        property real dpr: Screen.devicePixelRatio || 1
        property real nglyph: view.ramp.length
        property real contrast: view.picA ? view.picA.contrast : 1.1
        property real brightness: view.picA ? view.picA.brightness : 0
        property real time: view.t
        property vector4d areaA: view.areaA
        property vector4d dimsA: view.dimsOf(view.picA, view.trans === 3 ? view.focusCols : view.restingCols(view.picA))
        property vector4d areaB: view.areaB
        property vector4d dimsB: view.dimsOf(view.picB, view.trans === 3 ? view.focusCols : view.restingCols(view.picB))
        property real hasA: view.picA && view.picA.photo ? 1 : 0
        property real hasB: view.picB && view.picB.photo ? 1 : 0
        property color palA0: view.palOf(view.picA, 0)
        property color palA1: view.palOf(view.picA, 1)
        property color palA2: view.palOf(view.picA, 2)
        property real midA: view.picA ? view.picA.mid : 128
        property color palB0: view.palOf(view.picB, 0)
        property color palB1: view.palOf(view.picB, 1)
        property color palB2: view.palOf(view.picB, 2)
        property real midB: view.picB ? view.picB.mid : 128
        property real trans: view.trans
        property real prog: view.prog
        property real colourVer: view.colourVersion ? 1 : 0
        property real mode: view.colourSettings.mode
        property real forcePal: view.trans === 3 && view.colourVersion && view.focusCols < 45 ? 1 : 0
        property real cycleOn: view.cycle ? 1 : 0
        property real cyclePeriod: view.cyclePeriod
        property color cycA0: view.cycA[0]
        property color cycA1: view.cycA[1]
        property color cycA2: view.cycA[2]
        property color cycB0: view.cycB[0]
        property color cycB1: view.cycB[1]
        property color cycB2: view.cycB[2]
        property real glide: view.glide
        property real oldMode: view.oldSettings.mode
        property real oldCycleOn: view.oldSettings.cycle ? 1 : 0
        property color oldA0: view.oldA[0]
        property color oldA1: view.oldA[1]
        property color oldA2: view.oldA[2]
        property color oldB0: view.oldB[0]
        property color oldB1: view.oldB[1]
        property color oldB2: view.oldB[2]
        property color oldPalA0: view.palOf(view.picA, 0, view.oldSettings.palette)
        property color oldPalA1: view.palOf(view.picA, 1, view.oldSettings.palette)
        property color oldPalA2: view.palOf(view.picA, 2, view.oldSettings.palette)
        property color oldPalB0: view.palOf(view.picB, 0, view.oldSettings.palette)
        property color oldPalB1: view.palOf(view.picB, 1, view.oldSettings.palette)
        property color oldPalB2: view.palOf(view.picB, 2, view.oldSettings.palette)
        property real csweep: view.colourSweep ? 1 : 0
        property real shimmer: view.shimmer
        property real sweep: view.sweep ? 1 : 0
        property real sweepPeriod: view.sweepPeriod
        property real dim: view.dim
        property real drift: view.drift
        property real driftPeriod: view.driftPeriod
        property real ripple: view.ripple ? 1 : 0
        property real rippleEvery: view.rippleEvery
        property real decay: view.decay ? 1 : 0
        property real decayEvery: view.decayEvery
        property real crt: view.crt
        property real light: view.light
        property real lightX: view.lightX
        property real lightY: view.lightY
        property real lightUp: view.lightUp
        property real pulse: view.pulseAmount * Math.max(view.level, view.bass)
        property real lens: view.lens && view.lensX >= 0 ? 1 : 0
        property vector2d lensAt: Qt.vector2d(view.lensX, view.lensY)
        property real lensR: view.lensSize
        property real dust: view.dust ? 1 : 0
        property vector4d dustIdx: Qt.vector4d(view.dustIdx[0], view.dustIdx[1], view.dustIdx[2], 0)
        property vector4d frameA: view.frameOf(view.picA)
        property vector4d frameB: view.frameOf(view.picB)
    }

    // a wallpaper without its photo (made from the logo only): the PNG, as before
    Image {
        anchors.fill: parent
        fillMode: Image.PreserveAspectFit
        source: view.picA && !view.picA.photo ? view.picA.png : ""
        opacity: view.trans === 4 ? 1 - view.prog : 1
        smooth: true
    }
    Image {
        anchors.fill: parent
        fillMode: Image.PreserveAspectFit
        source: view.trans > 0 && view.picB && !view.picB.photo ? view.picB.png : ""
        opacity: view.prog
        smooth: true
    }

    // --- the terminal cursor: a prompt line under the art -------------------------------
    // A block cursor blinks there; now and then it types the picture's name, holds it,
    // and erases it. In the wallpaper's font, one character cell big, picture colours.
    Item {
        id: prompt
        readonly property var area: view.areaOf(view.picA)
        readonly property var dims: view.dimsOf(view.picA, view.columns > 0 ? view.columns : (view.picA ? view.picA.cols : 150))
        readonly property real cw: area.z / Math.max(1, dims.z)
        readonly property real ch: Math.max(9, area.w / Math.max(1, dims.w))
        property string typed: ""
        property int phase: 0                     // 0 waiting, 1 typing, 2 holding, 3 erasing
        property bool blinkOn: true
        x: area.x
        y: Math.min(area.y + area.w + ch * 0.4, view.height - ch * 1.2)
        width: area.z; height: ch
        visible: view.cursorOn && !!view.picA && !!view.picA.photo && !view.paused
        opacity: view.trans > 0 ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 400 } }
        readonly property string name: view.picA ? view.picA.name : ""
        onNameChanged: { typed = ""; phase = 0; wait.interval = 2500; wait.restart(); }
        onVisibleChanged: if (visible) { typed = ""; phase = 0; wait.interval = 2500; wait.restart(); }

        Row {
            Text {
                text: "❯ "
                font.family: view.picA ? view.picA.font : "monospace"
                font.pixelSize: prompt.ch * 64 / Math.max(1, view.lineH)
                color: view.palOf(view.picA, 1)
            }
            Text {
                text: prompt.typed
                font.family: view.picA ? view.picA.font : "monospace"
                font.pixelSize: prompt.ch * 64 / Math.max(1, view.lineH)
                color: view.palOf(view.picA, 0)
            }
            Rectangle {
                width: prompt.cw * 1.1 + 2; height: prompt.ch * 0.9
                anchors.verticalCenter: parent.verticalCenter
                color: view.palOf(view.picA, 0)
                opacity: prompt.phase === 1 || prompt.phase === 3 || prompt.blinkOn ? 0.9 : 0
            }
        }
        Timer { running: prompt.visible; interval: 530; repeat: true; onTriggered: prompt.blinkOn = !prompt.blinkOn }
        Timer {                                    // the pause before typing, and the hold
            id: wait
            running: false
            onTriggered: {
                if (prompt.phase === 0) { prompt.phase = 1; key.interval = 110; key.start(); }
                else if (prompt.phase === 2) { prompt.phase = 3; key.interval = 45; key.start(); }
            }
        }
        Timer {                                    // one key: a letter typed or erased
            id: key
            repeat: true
            onTriggered: {
                if (prompt.phase === 1) {
                    if (prompt.typed.length < prompt.name.length) {
                        prompt.typed = prompt.name.slice(0, prompt.typed.length + 1);
                        interval = 70 + Math.random() * 110;               // a human's rhythm
                    } else { stop(); prompt.phase = 2; wait.interval = 6000; wait.restart(); }
                } else if (prompt.phase === 3) {
                    if (prompt.typed.length > 0) prompt.typed = prompt.typed.slice(0, -1);
                    else { stop(); prompt.phase = 0; wait.interval = 20000 + Math.random() * 25000; wait.restart(); }
                } else stop();
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: !view.picA
        color: "#888"
        font.pixelSize: 18
        text: "Living ASCII wallpaper: start it with  wall live on"
    }
}
