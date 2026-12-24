pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    // Automatic colors from Matugen
    readonly property color bg: "{{colors.surface.default.hex}}"
    readonly property color surface: "{{colors.surface_container_high.default.hex}}"
    readonly property color fg: "{{colors.on_surface.default.hex}}"
    readonly property color muted: "{{colors.on_surface_variant.default.hex}}"
    readonly property color primary: "{{colors.primary.default.hex}}"
    readonly property color danger: "{{colors.error.default.hex}}"

    // Bar layout settings (automatically saved to settings.json)
    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 12
    property int barHeight: 28
    property string barPosition: "left"
    property bool floating: false
    property bool hug: true
    property bool showWifi: true
    property bool showWifiLabel: false
    property bool showBluetooth: true
    property bool showBluetoothLabel: false
    property bool showBattery: true
    property bool showBatteryLabel: true
    property bool batteryLowWarning: true
    property bool showClock: true
    property bool showDate: true
    property bool showMusic: true
    property bool showMusicCover: true
    property bool showMusicTime: true
    property bool showMusicControls: true
    property bool musicGlow: true
    property bool showMuslimtify: true
    property bool idleLockEnabled: true
    property int idleLockMinutes: 5
    property bool idleScreenOffEnabled: true
    property int idleScreenOffMinutes: 10
    property bool idleSuspendEnabled: true
    property int idleSuspendMinutes: 15
    readonly property int batteryLowThreshold: 20

    readonly property bool isVertical: barPosition === "left" || barPosition === "right"
    readonly property int minBarThickness: isVertical ? 36 : 24
    readonly property int maxBarThickness: 56
    readonly property int barThickness: Math.max(minBarThickness, Math.min(maxBarThickness, barHeight))
    readonly property int marginTop: floating ? 6 : 0
    readonly property int marginSide: floating ? 8 : 0
    readonly property int radius: floating ? 10 : 0
    // Global surface styling (shared by Bar, Screen Hug, and Notification Notch)
    readonly property real barOpacity: 0.62
    readonly property color barBgColor: Qt.rgba(bg.r, bg.g, bg.b, barOpacity)
    readonly property int hugThickness: 6
    readonly property int hugRadius: 12

    property FileView _settingsFile: FileView {
        path: Quickshell.shellPath("settings.json")
        blockLoading: true

        onLoaded: root._applySettings(text())
    }

    Component.onCompleted: {
        root._applySettings(root._settingsFile.text());
    }

    function _applySettings(raw) {
        try {
            const trimmed = (raw || "").trim();
            if (!trimmed) return;
            const data = JSON.parse(trimmed);
            if (typeof data.barHeight === "number")
                root.barHeight = Math.max(24, Math.min(56, data.barHeight));
            if (typeof data.barPosition === "string" && ["top", "bottom", "left", "right"].indexOf(data.barPosition) !== -1)
                root.barPosition = data.barPosition;
            if (typeof data.floating === "boolean")
                root.floating = data.floating;
            if (typeof data.hug === "boolean")
                root.hug = data.hug;
            if (typeof data.showWifi === "boolean")
                root.showWifi = data.showWifi;
            if (typeof data.showWifiLabel === "boolean")
                root.showWifiLabel = data.showWifiLabel;
            if (typeof data.showBluetooth === "boolean")
                root.showBluetooth = data.showBluetooth;
            if (typeof data.showBluetoothLabel === "boolean")
                root.showBluetoothLabel = data.showBluetoothLabel;
            if (typeof data.showBattery === "boolean")
                root.showBattery = data.showBattery;
            if (typeof data.showBatteryLabel === "boolean")
                root.showBatteryLabel = data.showBatteryLabel;
            if (typeof data.batteryLowWarning === "boolean")
                root.batteryLowWarning = data.batteryLowWarning;
            if (typeof data.showClock === "boolean")
                root.showClock = data.showClock;
            if (typeof data.showDate === "boolean")
                root.showDate = data.showDate;
            if (typeof data.showMusic === "boolean")
                root.showMusic = data.showMusic;
            if (typeof data.showMusicCover === "boolean")
                root.showMusicCover = data.showMusicCover;
            if (typeof data.showMusicTime === "boolean")
                root.showMusicTime = data.showMusicTime;
            if (typeof data.showMusicControls === "boolean")
                root.showMusicControls = data.showMusicControls;
            if (typeof data.musicGlow === "boolean")
                root.musicGlow = data.musicGlow;
            if (typeof data.showMuslimtify === "boolean")
                root.showMuslimtify = data.showMuslimtify;
            if (typeof data.idleLockEnabled === "boolean")
                root.idleLockEnabled = data.idleLockEnabled;
            if (typeof data.idleLockMinutes === "number")
                root.idleLockMinutes = Math.max(1, Math.min(180, Math.round(data.idleLockMinutes)));
            if (typeof data.idleScreenOffEnabled === "boolean")
                root.idleScreenOffEnabled = data.idleScreenOffEnabled;
            if (typeof data.idleScreenOffMinutes === "number")
                root.idleScreenOffMinutes = Math.max(1, Math.min(180, Math.round(data.idleScreenOffMinutes)));
            if (typeof data.idleSuspendEnabled === "boolean")
                root.idleSuspendEnabled = data.idleSuspendEnabled;
            if (typeof data.idleSuspendMinutes === "number")
                root.idleSuspendMinutes = Math.max(1, Math.min(180, Math.round(data.idleSuspendMinutes)));
        } catch (e) {
            console.warn("MinimalDots: failed to load settings.json:", e);
        }
    }

    function applyIdleSettings() {
        Quickshell.execDetached([
            "sh", "-c",
            "sleep 0.15; exec bash \"$HOME/.config/minimaldots/scripts/apply-idle.sh\""
        ]);
    }

    function saveSettings() {
        const data = {
            barHeight: root.barHeight,
            barPosition: root.barPosition,
            floating: root.floating,
            hug: root.hug,
            showWifi: root.showWifi,
            showWifiLabel: root.showWifiLabel,
            showBluetooth: root.showBluetooth,
            showBluetoothLabel: root.showBluetoothLabel,
            showBattery: root.showBattery,
            showBatteryLabel: root.showBatteryLabel,
            batteryLowWarning: root.batteryLowWarning,
            showClock: root.showClock,
            showDate: root.showDate,
            showMusic: root.showMusic,
            showMusicCover: root.showMusicCover,
            showMusicTime: root.showMusicTime,
            showMusicControls: root.showMusicControls,
            musicGlow: root.musicGlow,
            showMuslimtify: root.showMuslimtify,
            idleLockEnabled: root.idleLockEnabled,
            idleLockMinutes: root.idleLockMinutes,
            idleScreenOffEnabled: root.idleScreenOffEnabled,
            idleScreenOffMinutes: root.idleScreenOffMinutes,
            idleSuspendEnabled: root.idleSuspendEnabled,
            idleSuspendMinutes: root.idleSuspendMinutes
        };
        root._settingsFile.setText(JSON.stringify(data, null, 2) + "\n");
    }

    function resetSettings() {
        root.barHeight = 28;
        root.barPosition = "left";
        root.floating = false;
        root.hug = true;
        root.showWifi = true;
        root.showWifiLabel = false;
        root.showBluetooth = true;
        root.showBluetoothLabel = false;
        root.showBattery = true;
        root.showBatteryLabel = true;
        root.batteryLowWarning = true;
        root.showClock = true;
        root.showDate = true;
        root.showMusic = true;
        root.showMusicCover = true;
        root.showMusicTime = true;
        root.showMusicControls = true;
        root.musicGlow = true;
        root.showMuslimtify = true;
        root.idleLockEnabled = true;
        root.idleLockMinutes = 5;
        root.idleScreenOffEnabled = true;
        root.idleScreenOffMinutes = 10;
        root.idleSuspendEnabled = true;
        root.idleSuspendMinutes = 15;
        root.saveSettings();
        root.applyIdleSettings();
    }
}
