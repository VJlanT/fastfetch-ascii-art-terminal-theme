// The living wallpaper takes a picture with the settings that shape it as the picture
// carries them ("with", written by wall), not as its own settings are at that moment:
// Plasma can hand it "Picture" before "Puddle", so its own would be the previous sample's.
// Run by test.sh:  QT_QPA_PLATFORM=offscreen qmltestrunner -input tests/tst_receive.qml
import QtQuick
import QtTest
import "../plasma/living-ascii/contents/ui"

Item {
    width: 640; height: 360

    AsciiView { id: v; anchors.fill: parent; cfg: ({Puddle: false, Extend: false, Transition: "cut"}) }

    function pic(name, carried) {
        const p = {name: name, png: "", cols: 100, rows: 50, size: [1920, 1080], area: [460, 90, 1000, 900],
                   bw: 100, bh: 90, ratio: 0.9, pal: ["ffffff", "888888", "000000"],
                   puddle: {area: [300, 0, 1300, 1080], grow: 1.3, cols: 130, rows: 60},
                   ext: {area: [100, 90, 1700, 900], grow: 1.7, cols: 170},
                   extpuddle: {area: [0, 0, 1900, 1080], grow: 2.5, cols: 250, rows: 60}};
        if (carried) p.with = carried;
        return JSON.stringify(p);
    }
    // what the wallpaper took last: shown, or waiting for its photo
    function taken() { return v.waiting ? v.waiting.pic : v.picA; }

    TestCase {
        name: "receive"
        when: windowShown

        function test_the_settings_the_picture_carries() {
            // its own setting still off (Plasma not done), the picture says on: a puddle
            v.pictureJson = pic("a", {Puddle: true, Extend: false});
            wait(50);
            compare(taken().name, "a");
            compare(taken().grow, 1.3, "no puddle: the wallpaper's old setting used");
            // and back: its own setting now on, the next picture says off: none
            v.cfg = {Puddle: true, Extend: false, Transition: "cut"};
            v.pictureJson = pic("b", {Puddle: false, Extend: false});
            wait(50);
            compare(taken().name, "b");
            compare(taken().grow, undefined, "a puddle kept: the old setting used");
            // extended, with the puddle: the extension's own puddle
            v.pictureJson = pic("c", {Puddle: true, Extend: true});
            wait(50);
            compare(taken().grow, 2.5, "the extension with its puddle");
            v.pictureJson = pic("c2", {Puddle: false, Extend: true});
            wait(50);
            compare(taken().grow, 1.7, "the extension");
        }

        function test_switched_with_the_picture_on_screen() {
            // the picture came with the puddle off; then switched on: it takes it, no new picture
            v.cfg = {Puddle: false, Extend: false, Transition: "cut"};
            v.pictureJson = pic("f", {Puddle: false, Extend: false});
            wait(50);
            compare(taken().grow, undefined);
            v.cfg = {Puddle: true, Extend: false, Transition: "cut"};
            tryVerify(() => taken().grow === 1.3, 3000, "the puddle switched on did not reach the picture on screen");
            compare(taken().name, "f");
            // then extend on: the extension; then both off: neither
            v.cfg = {Puddle: true, Extend: true, Transition: "cut"};
            tryVerify(() => taken().grow === 2.5, 3000, "extend switched on (with the puddle: the extension's)");
            v.cfg = {Puddle: false, Extend: false, Transition: "cut"};
            tryVerify(() => taken().grow === undefined, 3000, "both switched off");
            // a sample's picture, its setting a moment later (Plasma): the picture's own, kept
            v.pictureJson = pic("g", {Puddle: true, Extend: false});
            wait(50);
            compare(taken().grow, 1.3);
            v.cfg = {Puddle: true, Extend: false, Transition: "cut"};
            wait(1200);
            compare(taken().name, "g");
            compare(taken().grow, 1.3, "the late setting undid the picture's own");
        }

        function test_unfold_now_and_then() {
            // unfold on: the picture switches to its extended look, and back, by itself
            v.cfg = {Puddle: false, Extend: false, Unfold: true, UnfoldEvery: 1, Transition: "cut"};
            v.pictureJson = pic("u", {Puddle: false, Extend: false});
            wait(50);
            compare(taken().grow, undefined, "it comes in its own look");
            tryVerify(() => taken().grow === 1.7, 3000, "it did not unfold");
            compare(taken().name, "u");
            tryVerify(() => taken().grow === undefined, 3000, "it did not fold back");
            // with the puddle on, unfolded: the extension's puddle
            v.cfg = {Puddle: true, Extend: false, Unfold: true, UnfoldEvery: 1, Transition: "cut"};
            tryVerify(() => taken().grow === 2.5, 4000, "unfolded with the puddle: not the extension's puddle");
            // a new picture comes in its own look again; unfold off: back to it, and stays
            v.cfg = {Puddle: false, Extend: false, Unfold: false, Transition: "cut"};
            tryVerify(() => taken().grow === undefined, 3000, "unfold off: not back to its own look");
            wait(1500);
            compare(taken().grow, undefined, "unfold off: it went on switching");
        }

        function test_without_carried_values() {
            // a picture written by an older wall: the wallpaper's own settings, as before
            v.cfg = {Puddle: true, Extend: false, Transition: "cut"};
            v.pictureJson = pic("d", null);
            wait(50);
            compare(taken().name, "d");
            compare(taken().grow, 1.3);
            v.cfg = {Puddle: false, Extend: false, Transition: "cut"};
            v.pictureJson = pic("e", null);
            wait(50);
            compare(taken().grow, undefined);
        }
    }
}
