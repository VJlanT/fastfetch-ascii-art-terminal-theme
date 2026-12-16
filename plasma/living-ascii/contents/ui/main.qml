/*
    Living ASCII: the Plasma side. Everything is drawn by AsciiView; the picture to
    show arrives in the "Picture" setting, written by `wall` (wall live on).
*/
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.taskmanager as TaskManager

WallpaperItem {
    id: root

    AsciiView {
        anchors.fill: parent
        cfg: root.configuration
        pictureJson: root.configuration.Picture || ""
        covered: root.covered
        onBattery: power.data["AC Adapter"] !== undefined && power.data["AC Adapter"]["Plugged in"] === false
        // music pulse: start `wall audio`, the sound level helper (it stops by itself)
        onNeedAudio: run.connectSource("sh -c 'setsid -f \"$HOME/.local/lib/living-ascii/wall\" audio >/dev/null 2>&1' #" + Date.now())
    }
    // battery or mains (no "AC Adapter" at all: a desktop computer, always mains)
    P5Support.DataSource { id: power; engine: "powermanagement"; connectedSources: ["AC Adapter"] }

    // is the desktop hidden? A window maximized or fullscreen, not minimized, on this
    // screen, desktop and activity
    TaskManager.VirtualDesktopInfo { id: desktopInfo }
    TaskManager.ActivityInfo { id: activityInfo }
    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        virtualDesktop: desktopInfo.currentDesktop
        activity: activityInfo.currentActivity
        screenGeometry: root.parent && root.parent.screenGeometry ? root.parent.screenGeometry : Qt.rect(0, 0, 0, 0)
        filterByVirtualDesktop: true
        filterByActivity: true
        filterByScreen: !!(root.parent && root.parent.screenGeometry)
        onDataChanged: root.checkCovered()
        onCountChanged: root.checkCovered()
    }
    property bool covered: false
    function checkCovered() {
        let hidden = false;
        for (let i = 0; i < tasks.count && !hidden; i++) {
            const at = tasks.index(i, 0);
            if (tasks.data(at, TaskManager.AbstractTasksModel.IsMinimized)) continue;
            hidden = tasks.data(at, TaskManager.AbstractTasksModel.IsMaximized) || tasks.data(at, TaskManager.AbstractTasksModel.IsFullScreen);
        }
        covered = !!hidden;
    }
    Timer { interval: 2000; repeat: true; running: true; onTriggered: root.checkCovered() }   // a safety net

    P5Support.DataSource {
        id: run
        engine: "executable"
        onNewData: source => disconnectSource(source)
    }
}
