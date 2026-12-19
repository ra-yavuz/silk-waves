import QtQuick
import org.kde.kwindowsystem
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager

WallpaperItem {
    id: wallpaper

    TaskManager.VirtualDesktopInfo { id: desktops }
    TaskManager.ActivityInfo { id: activities }
    TaskManager.TasksModel {
        id: maximized
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterNotMaximized: true
        filterMinimized: true
        filterHidden: true
        filterByScreen: true
        screenGeometry: Qt.rect(wallpaper.Screen.virtualX, wallpaper.Screen.virtualY,
                                wallpaper.Screen.width, wallpaper.Screen.height)
        filterByVirtualDesktop: true
        virtualDesktop: desktops.currentDesktop
        filterByActivity: true
        activity: activities.currentActivity
    }

    SilkWaves {
        anchors.fill: parent
        speed: (wallpaper.configuration?.Speed ?? 130) / 100
        audioEnabled: wallpaper.configuration?.AudioEnabled ?? true
        microphoneEnabled: wallpaper.configuration?.MicrophoneEnabled ?? false
        micSensitivity: (wallpaper.configuration?.MicSensitivity ?? 100) / 100
        strength: (wallpaper.configuration?.AudioStrength ?? 100) / 100
        animate: !wallpaper.configuration?.PauseWhenCovered ||
                 KWindowSystem.showingDesktop || maximized.count === 0
    }
}
