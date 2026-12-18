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
    readonly property real fireflies: c("Fireflies", false) ? Math.max(1, Math.min(12, Number(c("FirefliesCount", 5)))) : 0
    readonly property bool extend: c("Extend", false)
    readonly property bool puddle: c("Puddle", false)
    // unfold: now and then the picture switches to its extended look (or back), every so often
    readonly property bool unfold: c("Unfold", false)
    readonly property real unfoldEvery: Math.max(1, Number(c("UnfoldEvery", 90)))
    property bool unfolded: false                // switched from the look it came with
    Timer {
        id: unfoldTimer
        interval: view.unfoldEvery * 1000; repeat: true
        running: view.unfold && !view.paused
        onTriggered: {
            if (!view.picA || !view.picA.ext || view.waiting || view.trans) return;   // none, or busy: next time
            view.unfolded = !view.unfolded;
            view.receive(true);
        }
    }
    onUnfoldChanged: if (!unfold && unfolded) { unfolded = false; shapeApply.restart(); }
    readonly property real edgeLevel: ({black: 14, dark: 34, deep: 60})[c("DarkEdges", "keep")] || 0
    readonly property real dustThrough: ({black: 12, dark: 30})[c("DustThrough", "off")] || 0
    // dust through the picture: off, its black parts (luma under 12), or its dark ones (under 30)
    // dark edges: what is dark and reaches the picture's border melts into the background

    // --- smoothness: the rules every change follows -------------------------------------
    // 1. nothing pops: every effect has a level (0-1) that eases in and out
    // 2. the leaving picture leaves as it was: what shapes a picture (dark edges, dust
    //    through it, colours, columns) is its own "look", taken when it arrives
    // 3. what comes with a picture starts once it is on screen; what goes fades with the
    //    leaving picture, over what is left of its transition
    // 4. what goes on across pictures goes on (own grid, colours blending)
    // 5. rhythms are phases that run on, so changing a period never jumps
    // (bin/wall writes a picture's settings just before the picture, in one go)
    component Level: Item {
        visible: false
        property real want: 0                     // the setting: 0 off, else its strength
        property real amt: 0                      // the strength shown (kept while fading out)
        property real level: 0                    // 0-1, eased
        property real target: 0
        property int fade: 3000                   // how long it takes to come or go
        property int ms: fade
        readonly property real value: amt * level
        Behavior on level { NumberAnimation { duration: ms; easing.type: Easing.InOutSine } }
        Behavior on amt { enabled: level > 0; NumberAnimation { duration: fade; easing.type: Easing.InOutSine } }
        onWantChanged: settle.restart()
        function go(t, quick) { ms = quick || fade; if (t > 0) amt = want; if (target !== t) { target = t; level = t; } }
    }
    Level { id: shimmerL; want: view.shimmer }
    Level { id: sweepL; want: view.sweep ? 1 : 0 }
    Level { id: csweepL; want: view.colourSweep ? 1 : 0 }
    Level { id: rippleL; want: view.ripple ? 1 : 0 }
    Level { id: decayL; want: view.decay ? 1 : 0 }
    Level { id: crtL; want: view.crt }
    Level { id: lightL; want: view.light }
    Level { id: pulseL; want: view.pulseAmount }
    Level { id: lensL; want: view.lens ? 1 : 0; fade: 1200 }
    Level { id: dustL; want: view.dust ? 1 : 0 }
    Level { id: fliesL; want: view.fireflies }
    Level { id: trailL; want: view.trail ? 1 : 0; fade: 1200 }
    Level { id: driftL; want: view.drift; fade: 4000 }
    Level { id: breatheL; want: view.breathe ? 1 : 0; fade: 4000 }
    Level { id: dimL; want: 1 - view.dim }                     // how much darker (night dim)
    Level { id: cursorL; want: view.cursorOn ? 1 : 0; fade: 1200 }
    readonly property var levels: [shimmerL, sweepL, csweepL, rippleL, decayL, crtL, lightL, pulseL, lensL,
                                   dustL, fliesL, trailL, driftL, breatheL, dimL, cursorL]
    readonly property bool anyLevel: levels.some(l => l.level > 0)
    Timer {
        id: settle; interval: 400; running: true          // (and once at the start)
        onTriggered: {
            if (view.waiting) { interval = 50; restart(); return; }       // a picture is loading
            interval = 400;
            if (view.trans) {                     // going: with the leaving picture; coming: after
                const left = Math.max(300, transAnim.duration * (1 - view.prog));
                for (const l of view.levels) if (l.want <= 0 && l.target > 0) l.go(0, left);
                restart();
                return;
            }
            for (const l of view.levels) l.go(l.want > 0 ? 1 : 0);
        }
    }

    // what shapes a picture: each keeps the look it came with. A change alone (from the
    // settings) reaches the one on screen a moment later, its colours and columns gliding
    function looks() {
        return {edge: edgeLevel, through: dust ? dustThrough : 0, cols: columns,
                colours: JSON.parse(JSON.stringify(colourSettings))};
    }
    onEdgeLevelChanged: lookApply.restart()
    onDustThroughChanged: lookApply.restart()
    onDustChanged: lookApply.restart()
    onColumnsChanged: lookApply.restart()
    onColourSettingsChanged: lookApply.restart()
    Timer {
        id: lookApply; interval: 400
        onTriggered: {                     // to the newest picture: loading, coming, or on screen
            if (view.waiting) { view.waiting.pic.look = view.looks(); return; }
            const i = view.trans ? 1 - view.front : view.front, p = view.pics[i];
            if (!p) return;
            const look = view.looks(), before = p.look || look;
            if (i === view.front) {
                if (JSON.stringify(before.colours) !== JSON.stringify(look.colours)) {
                    view.oldSettings = view.glide < 1 ? view.oldSettings : before.colours;
                    glideAnim.restart();
                }
                if (before.edge !== look.edge || before.through !== look.through) {
                    view.lookFromEdge = before.edge; view.lookFromThrough = before.through; lookAnim.restart();
                }
                if (before.cols !== look.cols) {
                    view.colsFrom = view.restingCols(p); colsAnim.restart();
                }
            }
            const q = Object.assign({}, p, {look: look});
            view.pics = i === 0 ? [q, view.pics[1]] : [view.pics[0], q];
        }
    }
    function lookOf(p, k) { return p && p.look ? p.look[k] : 0; }
    function coloursOf(p) { return p && p.look && p.look.colours ? p.look.colours : colourSettings; }
    // the mouse lens steps aside while pictures change, gently
    property real lensCalm: trans > 0 ? 0 : 1
    Behavior on lensCalm { NumberAnimation { duration: 500; easing.type: Easing.InOutSine } }
    property real lookFromEdge: 0                // the dark edges / dust through it had
    property real lookFromThrough: 0
    property real lookK: 1
    NumberAnimation { id: lookAnim; target: view; property: "lookK"; from: 0; to: 1; duration: 2000; easing.type: Easing.InOutSine }
    property real colsFrom: 0
    property real colsK: 1
    NumberAnimation { id: colsAnim; target: view; property: "colsK"; from: 0; to: 1; duration: 1500; easing.type: Easing.InOutSine }

    // rhythms: phases (turns) that run on with the clock, at the speed each period sets
    property real phSweep: 0
    property real phDrift: 0
    property real nRipple: 0                     // ripple, decay: which event, how old (s)
    property real ageRipple: 0
    property real nDecay: 0
    property real ageDecay: 0
    property real phCycle: 0
    property real phBreathe: 0
    function advance(now) {
        let dt = now - t;
        if (dt < 0) dt = 0;                            // the clock wrapping
        dt = Math.min(dt, 0.25);                       // after a pause: no jump in the rhythms
        t = now;
        phSweep += dt / sweepPeriod; phDrift += dt / driftPeriod;
        phCycle += dt / cyclePeriod; phBreathe += dt / breathePeriod;
        ageRipple += dt; if (ageRipple >= rippleEvery) { ageRipple = 0; nRipple++; }
        ageDecay += dt; if (ageDecay >= decayEvery) { ageDecay = 0; nDecay++; }
    }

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
    readonly property bool hovering: (lens || trail) && hover !== null && hover.hovered
    readonly property point lensPoint: hovering ? mapFromItem(null, hover.point.scenePosition.x, hover.point.scenePosition.y) : Qt.point(-1, -1)
    onLensPointChanged: {
        lensX = hovering ? lensPoint.x : -1; lensY = hovering ? lensPoint.y : -1;
        if (trail && hovering) trailPush(lensPoint.x, lensPoint.y);
    }

    // --- pointer trail: its last 16 places, each scattering into a few characters -----
    readonly property bool trail: c("Trail", false)
    readonly property real trailLife: Math.max(0.4, Number(c("TrailLength", 1.2)))
    property var trailPts: []
    property bool trailAlive: false
    function trailPush(x, y) {
        const last = trailPts[trailPts.length - 1];
        if (last && Math.hypot(x - last.x, y - last.y) < 14) return;     // every 14 px moved
        const now = ((Date.now() - t0) / 1000) % 3600;
        trailPts = trailPts.concat([{x: x, y: y, t: now}]).slice(-16);
        advance(now); trailAlive = true; trailEnd.restart();
    }
    Timer { id: trailEnd; interval: view.trailLife * 1000 + 200; onTriggered: { view.trailAlive = false; view.trailPts = []; } }
    function tpt(i) { return trailPts[i] || {x: -9999, y: -9999, t: -1000}; }
    function trailXY(j) { const a = tpt(2 * j), b = tpt(2 * j + 1); return Qt.vector4d(a.x, a.y, b.x, b.y); }
    function trailT(j) { return Qt.vector4d(tpt(4 * j).t, tpt(4 * j + 1).t, tpt(4 * j + 2).t, tpt(4 * j + 3).t); }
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
    // (eased: a change of its hours moves the sun, it does not jump)
    property real sunX: lightX
    property real sunY: lightY
    property real sunUp: lightUp
    Behavior on sunX { NumberAnimation { duration: 3000; easing.type: Easing.InOutSine } }
    Behavior on sunY { NumberAnimation { duration: 3000; easing.type: Easing.InOutSine } }
    Behavior on sunUp { NumberAnimation { duration: 3000; easing.type: Easing.InOutSine } }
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
    readonly property bool moving: animated || coloursOf(picA).cycle || (trans > 0 && coloursOf(picB).cycle) || anyLevel || trailAlive || (lens && lensX >= 0)
                                   || transAnim.running || glideAnim.running || colsAnim.running || lookAnim.running || (coloursOf(picA).source === "tour" && coloursOf(picA).cycle)
    Timer {
        interval: 1000 / view.frameRate; repeat: true
        running: view.moving && view.visible && !view.paused
        onTriggered: view.advance(((Date.now() - view.t0) / 1000) % 3600)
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
    // their edge maps (dark edges), loaded with them, kept with them when they swap roles
    Image { id: edge0; visible: false; smooth: true; asynchronous: true; onStatusChanged: view.loaded() }
    Image { id: edge1; visible: false; smooth: true; asynchronous: true; onStatusChanged: view.loaded() }
    function edgeOf(i) { return i === 0 ? edge0 : edge1; }
    function edgeReady(i) { const p = pics[i], e = edgeOf(i); return p && p.edge && e.status === Image.Ready ? 1 : 0; }

    onPictureJsonChanged: receive()
    // Extend or Puddle switched on its own (the picture unchanged): the picture on screen
    // takes it, with a transition, once nothing is arriving. It uses our settings, not the
    // ones the picture carries (those were the settings when it came)
    onExtendChanged: shapeApply.restart()
    onPuddleChanged: shapeApply.restart()
    Timer {
        id: shapeApply; interval: 600
        onTriggered: {
            if (view.waiting || view.trans) { restart(); return; }
            view.receive(true);
        }
    }
    Component.onCompleted: { receive(); Qt.callLater(() => view.veilReady = true); }

    function receive(ours) {
        let p;
        try { p = JSON.parse(pictureJson); } catch (e) { return; }
        if (!p || !p.name) return;
        // extended (extend-pictures): the wider photo instead, its own size and area.
        // The settings that shape it: the values it carries (written with it by wall: Plasma
        // may hand them to us after the picture), else (or switched since: ours) ours
        if (!ours) { shapeApply.stop(); unfolded = false; if (unfoldTimer.running) unfoldTimer.restart(); }
        const w = ours ? {} : p.with || {};
        const extendIt = (w.Extend !== undefined ? w.Extend : extend) !== unfolded;   // (unfolded: the other look)
        const puddleIt = w.Puddle !== undefined ? w.Puddle : puddle;
        if (extendIt && p.ext) {
            for (const k in p.ext) p[k] = p.ext[k];
            if (!p.ext.edge) delete p.edge;                  // (the narrow photo's: not this one's)
            // and its puddle, made around the extension (its sides fade out: above and below)
            if (puddleIt && p.extpuddle) for (const k in p.extpuddle) p[k] = p.extpuddle[k];
        } else if (puddleIt && p.puddle) {
            // its puddle (logo-wallpapers --puddles): a bigger photo, the picture itself the
            // same on screen, and the edge map made on it
            for (const k in p.puddle) p[k] = p.puddle[k];
        }
        p.look = looks();                                    // the levels it comes with
        lookApply.stop();
        if (transAnim.running) { transAnim.stop(); finish(); }
        // same picture, redrawn (its photo the same): in place. Shown otherwise (its
        // extension or puddle came, or went): a transition, as for another picture
        if (picA && picA.name === p.name && (picA.photo || "") === (p.photo || "")) {
            pics = front === 0 ? [p, pics[1]] : [pics[0], p];
            return;
        }
        const slot = picA ? 1 - front : front;
        waiting = {slot: slot, pic: p};
        const img = imageOf(slot), url = p.photo || "";
        edgeOf(slot).source = p.edge || "";                  // the edge map comes with it
        if (img.source.toString() === url && (img.status === Image.Ready || url === "")) loaded();
        else img.source = url;
        if (url === "") loaded();
    }

    function loaded() {
        if (!waiting) return;
        const img = imageOf(waiting.slot);
        if (waiting.pic.photo && img.status !== Image.Ready && img.status !== Image.Error) return;
        const e = edgeOf(waiting.slot);                      // and its edge map: no flash without it
        if (waiting.pic.edge && e.status !== Image.Ready && e.status !== Image.Error) return;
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
    function finish() {
        front = 1 - front; trans = 0; prog = 0;
    }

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
        // rows in step with the art's own (one formula: no jump when n reaches its columns)
        const rows = p.cols && p.rows ? Math.max(1, Math.round(n * p.rows / p.cols)) : Math.max(1, Math.round(n * p.ratio / 2));
        return Qt.vector4d(p.bw, p.bh, n, rows);
    }
    function mixArea(a, b, k) { return Qt.vector4d(a.x + (b.x - a.x) * k, a.y + (b.y - a.y) * k, a.z + (b.z - a.z) * k, a.w + (b.w - a.w) * k); }
    function ease(x) { return x * x * (3 - 2 * x); }

    // columns of the picture on screen when no transition changes them
    function restingCols(p) {
        if (!p) return 150;
        const own = lookOf(p, "cols");
        // an extended picture (wider than its photo): the same character size as the photo alone
        let base = own > 0 ? own * (p.grow || 1) : p.cols;
        if (p === picA && colsK < 1) base = colsFrom + (base - colsFrom) * ease(colsK);   // columns changed: glide
        if (breatheL.level > 0) {
            const b = breatheMin + (breatheMax - breatheMin) * (0.5 - 0.5 * Math.cos(2 * Math.PI * phBreathe));
            base = base + (b - base) * breatheL.level;
        }
        return pulseL.value > 0 ? base * (1 - 0.05 * pulseL.value * bass) : base;   // breathes with the bass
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
    function palOf(p, i, kind) { const q = picPal(p, kind === undefined ? coloursOf(p).palette : kind); return q ? col(q[i]) : Qt.color("white"); }
    // the 3 colours a picture cycles through: its own, or the same chosen ones for all
    function cyclePalFor(p, s) {
        if (s.source === "custom") return s.custom.map(x => Qt.color(x));
        if (s.source === "tour") {
            // each palette holds, then its colours glide into the next palette's over the
            // last 30 % of its turn (no jump from one palette to the next)
            const keys = Object.keys(presets), pos = phCycle / 3, i = Math.floor(pos);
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
    readonly property var cycA: cyclePalFor(picA, coloursOf(picA))
    readonly property var cycB: cyclePalFor(picB, coloursOf(picB))

    // a change of colours (mode, cycling, palette) alone glides the picture on screen
    // from its old ones to the new (see lookApply)
    property var oldSettings: colourSettings
    property real glide: 1
    NumberAnimation { id: glideAnim; target: view; property: "glide"; from: 0; to: 1; duration: 1500; easing.type: Easing.InOutSine }
    readonly property var oldA: cyclePalFor(picA, oldSettings)
    readonly property var oldB: cycB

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
        property real modeA: view.coloursOf(view.picA).mode
        property real modeB: view.coloursOf(view.picB).mode
        property real forcePal: view.trans === 3 && view.colourVersion && view.focusCols < 45 ? 1 : 0
        property real cycleOnA: view.coloursOf(view.picA).cycle ? 1 : 0
        property real cycleOnB: view.coloursOf(view.picB).cycle ? 1 : 0
        property real phCycle: view.phCycle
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
        property real csweep: csweepL.value
        property real shimmer: shimmerL.value
        property real sweep: sweepL.value
        property real phSweep: view.phSweep
        property real dim: 1 - dimL.value
        property real drift: driftL.value
        property real phDrift: view.phDrift
        property real ripple: rippleL.value
        property real nRipple: view.nRipple
        property real ageRipple: view.ageRipple
        property real decay: decayL.value
        property real nDecay: view.nDecay
        property real ageDecay: view.ageDecay
        property real decayLife: Math.min(10, view.decayEvery * 0.9)
        property real crt: crtL.value
        property real light: lightL.value
        property real lightX: view.sunX
        property real lightY: view.sunY
        property real lightUp: view.sunUp
        property real pulse: pulseL.value * Math.max(view.level, view.bass)
        property real lens: view.lensX >= 0 ? lensL.value * view.lensCalm : 0
        property vector2d lensAt: Qt.vector2d(view.lensX, view.lensY)
        property real lensR: view.lensSize
        property real dust: dustL.value
        property real throughA: view.lookOf(view.picA, "through")
        property real throughB: view.lookOf(view.picB, "through")
        property real fireflies: fliesL.level > 0.001 ? fliesL.amt : 0
        property real fliesIn: fliesL.level
        property real edgeLevelA: view.lookOf(view.picA, "edge")
        property real edgeFromA: view.lookK < 1 ? view.lookFromEdge : view.lookOf(view.picA, "edge")
        property real throughFromA: view.lookK < 1 ? view.lookFromThrough : view.lookOf(view.picA, "through")
        property real lookK: view.lookK
        property real edgeLevelB: view.lookOf(view.picB, "edge")
        property real hasEdgeA: view.edgeReady(view.front)
        property real hasEdgeB: view.edgeReady(1 - view.front)
        property var edgeA: view.front === 0 ? edge0 : edge1
        property var edgeB: view.front === 0 ? edge1 : edge0
        property real trailOn: view.trailAlive ? trailL.value : 0
        property real trailLife: view.trailLife
        property vector4d trail0: view.trailXY(0)
        property vector4d trail1: view.trailXY(1)
        property vector4d trail2: view.trailXY(2)
        property vector4d trail3: view.trailXY(3)
        property vector4d trail4: view.trailXY(4)
        property vector4d trail5: view.trailXY(5)
        property vector4d trail6: view.trailXY(6)
        property vector4d trail7: view.trailXY(7)
        property vector4d trailT0: view.trailT(0)
        property vector4d trailT1: view.trailT(1)
        property vector4d trailT2: view.trailT(2)
        property vector4d trailT3: view.trailT(3)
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
    // and erases it. In the wallpaper's font and the picture's colours, at one fixed medium
    // size (1/60 of the screen's height: 18 px at 1080p): not the picture's character size,
    // which breathing, the music pulse and a change of columns keep changing.
    Item {
        id: prompt
        readonly property var area: view.areaOf(view.picA)
        readonly property real ch: Math.round(view.height / 60)
        readonly property real cw: ch * 0.6                      // a monospaced cell
        property string typed: ""
        property int phase: 0                     // 0 waiting, 1 typing, 2 holding, 3 erasing
        property bool blinkOn: true
        x: area.x
        y: Math.min(area.y + area.w + ch * 0.4, view.height - ch * 1.2)
        width: area.z; height: ch
        visible: cursorL.level > 0 && !!view.picA && !!view.picA.photo && !view.paused
        property real shown: view.trans > 0 ? 0 : 1
        Behavior on shown { NumberAnimation { duration: 400 } }
        opacity: shown * cursorL.level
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
