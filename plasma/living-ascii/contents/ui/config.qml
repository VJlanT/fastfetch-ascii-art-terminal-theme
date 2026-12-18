/*
    Settings page of Living ASCII (right-click the desktop > Desktop and Wallpaper),
    in the three families of the demo: transitions, reactions, colours.
*/
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kquickcontrols as KQuickControls
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: root
    twinFormLayouts: parentLayout
    property alias formLayout: root

    // string settings, kept in step with their combo boxes below
    property string cfg_Transition
    property string cfg_ColourMode
    property string cfg_CycleSource
    property string cfg_Palette
    property alias cfg_TransitionColour: transColour.checked
    property alias cfg_Speed: speed.value
    property alias cfg_Columns: columns.value
    property alias cfg_Breathe: breathe.checked
    property alias cfg_BreatheMin: breatheMin.value
    property alias cfg_BreatheMax: breatheMax.value
    property alias cfg_BreathePeriod: breathePeriod.value
    property alias cfg_Shimmer: shimmer.checked
    property alias cfg_ShimmerAmount: shimmerAmount.value
    property alias cfg_Sweep: sweep.checked
    property alias cfg_SweepEvery: sweepEvery.value
    property alias cfg_NightDim: nightDim.checked
    property alias cfg_Drift: drift.checked
    property real cfg_DriftAmount
    property alias cfg_DriftPeriod: driftPeriod.value
    property alias cfg_Cursor: cursor.checked
    property alias cfg_Ripple: ripple.checked
    property alias cfg_RippleEvery: rippleEvery.value
    property alias cfg_Decay: decay.checked
    property alias cfg_DecayEvery: decayEvery.value
    property alias cfg_Crt: crt.checked
    property real cfg_CrtStrength
    property alias cfg_Sunlight: sunlight.checked
    property real cfg_LightStrength
    property alias cfg_LightFrom: lightFrom.value
    property alias cfg_LightTo: lightTo.value
    property alias cfg_Pulse: pulse.checked
    property real cfg_PulseStrength
    property alias cfg_Lens: lens.checked
    property alias cfg_LensSize: lensSize.value
    property alias cfg_Dust: dust.checked
    property alias cfg_Fireflies: fireflies.checked
    property alias cfg_FirefliesCount: firefliesCount.value
    property alias cfg_Trail: trail.checked
    property real cfg_TrailLength
    property string cfg_DustThrough
    property string cfg_DarkEdges
    property alias cfg_Extend: extend.checked
    property alias cfg_Unfold: unfold.checked
    property alias cfg_Puddle: puddle.checked
    property alias cfg_ColourByHour: byHour.checked
    property alias cfg_Cycle: cycle.checked
    property alias cfg_CyclePeriod: cyclePeriod.value
    property alias cfg_Custom1: custom1.color
    property alias cfg_Custom2: custom2.color
    property alias cfg_Custom3: custom3.color
    property alias cfg_ColourSweep: colourSweep.checked
    property alias cfg_Fps: fps.value
    property alias cfg_PauseCovered: pauseCovered.checked
    property alias cfg_BatteryFps: batteryFps.value

    component Choice: QQC2.ComboBox {
        property string setting
        signal picked(string value)
        textRole: "text"
        valueRole: "value"
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(setting))
        onSettingChanged: currentIndex = Math.max(0, indexOfValue(setting))
        onActivated: picked(currentValue)
    }

    // ---- transitions -------------------------------------------------------------
    Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Transitions: when the picture changes" }
    Choice {
        Kirigami.FormData.label: "Transition:"
        model: [{text: "Morph: down the ramp and back up", value: "morph"},
                {text: "Focus: coarse blocks, then sharp again", value: "focus"},
                {text: "Type-in: printed like the terminal", value: "typein"},
                {text: "Fade", value: "fade"},
                {text: "None", value: "cut"}]
        setting: root.cfg_Transition
        onPicked: v => root.cfg_Transition = v
    }
    QQC2.CheckBox { id: transColour; text: "Colour version (through the 3 colours, or white first)" }
    RowLayout {
        Kirigami.FormData.label: "Speed:"
        QQC2.Slider { id: speed; from: 0.3; to: 3; stepSize: 0.1 }
        QQC2.Label { text: speed.value.toFixed(1) + "×" }
    }

    // ---- reactions -----------------------------------------------------------------
    Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Reactions: on the picture on screen" }
    RowLayout {
        Kirigami.FormData.label: "Columns:"
        QQC2.SpinBox { id: columns; from: 0; to: 400; stepSize: 10 }
        QQC2.Label { text: columns.value === 0 ? "as the PNG (by format: 150 to 300)" : "same number for every picture, in the same space" }
    }
    QQC2.CheckBox { id: breathe; text: "Breathing: the resolution rises and falls" }
    RowLayout {
        Kirigami.FormData.label: "Between:"
        enabled: breathe.checked
        QQC2.SpinBox { id: breatheMin; from: 10; to: 400; stepSize: 10 }
        QQC2.Label { text: "and" }
        QQC2.SpinBox { id: breatheMax; from: 10; to: 400; stepSize: 10 }
        QQC2.Label { text: "columns, one breath every" }
        QQC2.SpinBox { id: breathePeriod; from: 2; to: 120 }
        QQC2.Label { text: "s" }
    }
    QQC2.CheckBox { id: shimmer; text: "Shimmer: characters flicker along the ramp" }
    RowLayout {
        Kirigami.FormData.label: "Amount:"
        enabled: shimmer.checked
        QQC2.Slider { id: shimmerAmount; from: 0.005; to: 0.2; stepSize: 0.005 }
        QQC2.Label { text: Math.round(shimmerAmount.value * 100) + "% of the characters" }
    }
    QQC2.CheckBox { id: sweep; text: "Light sweep" }
    RowLayout {
        Kirigami.FormData.label: "Every:"
        enabled: sweep.checked || colourSweep.checked
        QQC2.SpinBox { id: sweepEvery; from: 2; to: 120 }
        QQC2.Label { text: "seconds (light and colour sweeps)" }
    }
    QQC2.CheckBox { id: drift; text: "Drift: the photo slides and zooms slowly under the characters" }
    RowLayout {
        Kirigami.FormData.label: "Zoom up to:"
        enabled: drift.checked
        QQC2.SpinBox { from: 2; to: 30; value: Math.round(root.cfg_DriftAmount * 100); onValueModified: root.cfg_DriftAmount = value / 100 }
        QQC2.Label { text: "percent, one sway every" }
        QQC2.SpinBox { id: driftPeriod; from: 20; to: 600; stepSize: 10 }
        QQC2.Label { text: "seconds" }
    }
    QQC2.CheckBox { id: cursor; text: "Terminal cursor under the art (types the picture's name now and then)" }
    QQC2.CheckBox { id: ripple; text: "Ripple: now and then a slow ring spreads through the characters" }
    RowLayout {
        Kirigami.FormData.label: "Every:"
        enabled: ripple.checked
        QQC2.SpinBox { id: rippleEvery; from: 10; to: 600; stepSize: 5 }
        QQC2.Label { text: "seconds" }
    }
    QQC2.CheckBox { id: decay; text: "Decay: patches of characters crumble and build up again" }
    RowLayout {
        Kirigami.FormData.label: "Every:"
        enabled: decay.checked
        QQC2.SpinBox { id: decayEvery; from: 10; to: 600; stepSize: 5 }
        QQC2.Label { text: "seconds" }
    }
    QQC2.CheckBox { id: crt; text: "Old screen: a band rolling down, scanlines, a slight flicker" }
    RowLayout {
        Kirigami.FormData.label: "Strength:"
        enabled: crt.checked
        QQC2.SpinBox { from: 10; to: 100; stepSize: 10; value: Math.round(root.cfg_CrtStrength * 100); onValueModified: root.cfg_CrtStrength = value / 100 }
        QQC2.Label { text: "percent" }
    }
    QQC2.CheckBox { id: sunlight; text: "Sunlight: a light crosses the picture with the hours of the day" }
    RowLayout {
        Kirigami.FormData.label: "Light:"
        enabled: sunlight.checked
        QQC2.SpinBox { from: 10; to: 100; stepSize: 10; value: Math.round(root.cfg_LightStrength * 100); onValueModified: root.cfg_LightStrength = value / 100 }
        QQC2.Label { text: "percent, from" }
        QQC2.SpinBox { id: lightFrom; from: 0; to: 23 }
        QQC2.Label { text: "h to" }
        QQC2.SpinBox { id: lightTo; from: 1; to: 24 }
        QQC2.Label { text: "h" }
    }
    QQC2.CheckBox { id: pulse; text: "Music pulse: the picture beats with the sound playing (level only, on this computer)" }
    RowLayout {
        Kirigami.FormData.label: "Strength:"
        enabled: pulse.checked
        QQC2.SpinBox { from: 10; to: 100; stepSize: 10; value: Math.round(root.cfg_PulseStrength * 100); onValueModified: root.cfg_PulseStrength = value / 100 }
        QQC2.Label { text: "percent" }
    }
    QQC2.CheckBox { id: lens; text: "Mouse lens: finer characters around the pointer" }
    RowLayout {
        Kirigami.FormData.label: "Lens radius:"
        enabled: lens.checked
        QQC2.SpinBox { id: lensSize; from: 40; to: 600; stepSize: 20 }
        QQC2.Label { text: "pixels" }
    }
    Choice {
        Kirigami.FormData.label: "Dark edges:"
        model: [{text: "Keep them", value: "keep"},
                {text: "Black ones melt into the background", value: "black"},
                {text: "Dark ones too", value: "dark"},
                {text: "Deep: darker greys too", value: "deep"}]
        setting: root.cfg_DarkEdges
        onPicked: v => root.cfg_DarkEdges = v
    }
    QQC2.CheckBox { id: extend; text: "Extend narrow pictures: their background continued on both sides, fading into the black (made by liv extend)" }
    QQC2.CheckBox { id: unfold; text: "Unfold now and then: the picture switches to its extended look, and later back" }
    QQC2.CheckBox { id: puddle; text: "Puddle of colour: each picture's edge colours run a little way into the black (made in the background)" }
    QQC2.CheckBox { id: dust; text: "Dust: faint characters drifting up through the black" }
    Choice {
        Kirigami.FormData.label: "Dust through the picture:"
        enabled: dust.checked
        model: [{text: "Off: only around it", value: "off"},
                {text: "Its black parts", value: "black"},
                {text: "Its dark parts too", value: "dark"}]
        setting: root.cfg_DustThrough
        onPicked: (value) => root.cfg_DustThrough = value
    }
    QQC2.CheckBox { id: fireflies; text: "Fireflies: points of light wandering through the black, lighting the picture as they pass" }
    RowLayout {
        Kirigami.FormData.label: "How many:"
        enabled: fireflies.checked
        QQC2.SpinBox { id: firefliesCount; from: 1; to: 12 }
    }
    QQC2.CheckBox { id: trail; text: "Pointer trail: moving the mouse leaves characters that scatter like dust" }
    RowLayout {
        Kirigami.FormData.label: "Trail lasts:"
        enabled: trail.checked
        QQC2.SpinBox { from: 4; to: 30; stepSize: 2; value: Math.round(root.cfg_TrailLength * 10); onValueModified: root.cfg_TrailLength = value / 10 }
        QQC2.Label { text: "tenths of a second" }
    }
    QQC2.CheckBox { id: nightDim; text: "Dimmer at night" }

    // ---- colours -----------------------------------------------------------------
    Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Colours" }
    Choice {
        Kirigami.FormData.label: "Colour mode:"
        enabled: !byHour.checked
        model: [{text: "Original", value: "original"},
                {text: "Palette (the 3 theme colours)", value: "palette"},
                {text: "Monochrome", value: "mono"},
                {text: "Duotone", value: "duo"},
                {text: "White", value: "white"},
                {text: "Boosted (outside your rule)", value: "boosted"}]
        setting: root.cfg_ColourMode
        onPicked: v => root.cfg_ColourMode = v
    }
    Choice {
        Kirigami.FormData.label: "The picture's colours:"
        model: [{text: "Main (the most used)", value: "main"},
                {text: "Spread (the 3 farthest apart)", value: "spread"}]
        setting: root.cfg_Palette
        onPicked: v => root.cfg_Palette = v
    }
    QQC2.CheckBox { id: byHour; text: "Colours by the hour (day original, dusk duotone, night monochrome)" }
    QQC2.CheckBox { id: cycle; text: "Palette cycling" }
    Choice {
        Kirigami.FormData.label: "Colours to cycle:"
        enabled: cycle.checked
        model: [{text: "The picture's 3 colours", value: "picture"},
                {text: "Synthwave (outside your rule)", value: "synthwave"},
                {text: "Sunset (outside your rule)", value: "sunset"},
                {text: "Ocean (outside your rule)", value: "ocean"},
                {text: "Forest (outside your rule)", value: "forest"},
                {text: "Fire (outside your rule)", value: "fire"},
                {text: "Ice (outside your rule)", value: "ice"},
                {text: "Neon (outside your rule)", value: "neon"},
                {text: "Gold and silver (outside your rule)", value: "gold"},
                {text: "A tour of all the palettes (outside your rule)", value: "tour"},
                {text: "My own 3 colours (outside your rule)", value: "custom"}]
        setting: root.cfg_CycleSource
        onPicked: v => root.cfg_CycleSource = v
    }
    RowLayout {
        Kirigami.FormData.label: "My 3 colours:"
        enabled: cycle.checked && root.cfg_CycleSource === "custom"
        KQuickControls.ColorButton { id: custom1 }
        KQuickControls.ColorButton { id: custom2 }
        KQuickControls.ColorButton { id: custom3 }
    }
    RowLayout {
        Kirigami.FormData.label: "One step every:"
        enabled: cycle.checked
        QQC2.Slider { id: cyclePeriod; from: 0.5; to: 10; stepSize: 0.5 }
        QQC2.Label { text: cyclePeriod.value.toFixed(1) + " s" }
    }
    QQC2.CheckBox { id: colourSweep; text: "Colour sweep: a band shows the original colours" }

    // ---- cost ------------------------------------------------------------------------
    Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Smoothness" }
    RowLayout {
        Kirigami.FormData.label: "Frames per second:"
        QQC2.SpinBox { id: fps; from: 5; to: 60 }
        QQC2.Label { text: "only while something moves; a still picture costs nothing" }
    }
    QQC2.CheckBox { id: pauseCovered; text: "Stop moving while a maximized or fullscreen window hides the desktop" }
    RowLayout {
        Kirigami.FormData.label: "On battery:"
        QQC2.SpinBox { id: batteryFps; from: 0; to: 60; stepSize: 5 }
        QQC2.Label { text: "frames per second at most (0: as on mains)" }
    }
}
