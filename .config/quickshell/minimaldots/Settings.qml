import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

FloatingWindow {
    id: win
    property bool isOpen: false
    signal aboutRequested()
    title: "MinimalDots Settings"
    width: 420
    height: 540
    implicitWidth: 420
    implicitHeight: 540
    minimumSize: Qt.size(380, 420)
    visible: win.isOpen
    color: Theme.bg

    // Expand/collapse state for all tree nodes
    property bool barExpanded: true
    property bool hugExpanded: false
    property bool modulesExpanded: true
    property bool clockExpanded: false
    property bool dateExpanded: false
    property bool musicExpanded: true
    property bool wifiExpanded: true
    property bool bluetoothExpanded: true
    property bool batteryExpanded: true
    property bool muslimtifyExpanded: false
    property bool idleExpanded: false
    property bool actionsExpanded: true

    // Idle settings stored directly in settings.json so they work even if
    // update.sh preserved an older Theme.qml (for Matugen colors).
    property bool idleLockEnabled: true
    property int idleLockMinutes: 5
    property bool idleScreenOffEnabled: true
    property int idleScreenOffMinutes: 10
    property bool idleSuspendEnabled: true
    property int idleSuspendMinutes: 15

    FileView {
        id: idleSettingsFile
        path: Quickshell.shellPath("settings.json")
        blockLoading: true
        onLoaded: win.loadIdleSettings(text())
    }

    Component.onCompleted: win.loadIdleSettings(idleSettingsFile.text())

    function loadIdleSettings(raw) {
        try {
            const trimmed = (raw || "").trim();
            if (!trimmed) return;
            const data = JSON.parse(trimmed);
            if (typeof data.idleLockEnabled === "boolean")
                win.idleLockEnabled = data.idleLockEnabled;
            if (typeof data.idleLockMinutes === "number" && !isNaN(data.idleLockMinutes))
                win.idleLockMinutes = Math.max(1, Math.min(180, Math.round(data.idleLockMinutes)));
            if (typeof data.idleScreenOffEnabled === "boolean")
                win.idleScreenOffEnabled = data.idleScreenOffEnabled;
            if (typeof data.idleScreenOffMinutes === "number" && !isNaN(data.idleScreenOffMinutes))
                win.idleScreenOffMinutes = Math.max(1, Math.min(180, Math.round(data.idleScreenOffMinutes)));
            if (typeof data.idleSuspendEnabled === "boolean")
                win.idleSuspendEnabled = data.idleSuspendEnabled;
            if (typeof data.idleSuspendMinutes === "number" && !isNaN(data.idleSuspendMinutes))
                win.idleSuspendMinutes = Math.max(1, Math.min(180, Math.round(data.idleSuspendMinutes)));
        } catch (e) {
            console.warn("MinimalDots: failed to read idle settings:", e);
        }
    }

    function saveAndApplyIdle() {
        // Mirror onto Theme if those properties exist in the loaded Theme.qml
        try {
            if ("idleLockEnabled" in Theme) Theme.idleLockEnabled = win.idleLockEnabled;
            if ("idleLockMinutes" in Theme) Theme.idleLockMinutes = win.idleLockMinutes;
            if ("idleScreenOffEnabled" in Theme) Theme.idleScreenOffEnabled = win.idleScreenOffEnabled;
            if ("idleScreenOffMinutes" in Theme) Theme.idleScreenOffMinutes = win.idleScreenOffMinutes;
            if ("idleSuspendEnabled" in Theme) Theme.idleSuspendEnabled = win.idleSuspendEnabled;
            if ("idleSuspendMinutes" in Theme) Theme.idleSuspendMinutes = win.idleSuspendMinutes;
        } catch (e) {}

        // Merge into settings.json directly so older Theme.qml won't drop idle keys
        let data = {};
        try {
            const trimmed = (idleSettingsFile.text() || "").trim();
            if (trimmed) data = JSON.parse(trimmed);
        } catch (e) {
            data = {};
        }
        data.idleLockEnabled = win.idleLockEnabled;
        data.idleLockMinutes = win.idleLockMinutes;
        data.idleScreenOffEnabled = win.idleScreenOffEnabled;
        data.idleScreenOffMinutes = win.idleScreenOffMinutes;
        data.idleSuspendEnabled = win.idleSuspendEnabled;
        data.idleSuspendMinutes = win.idleSuspendMinutes;
        idleSettingsFile.setText(JSON.stringify(data, null, 2) + "\n");

        Quickshell.execDetached([
            "bash",
            Quickshell.env("HOME") + "/.config/minimaldots/scripts/apply-idle.sh",
            "--values",
            win.idleLockEnabled ? "true" : "false",
            String(win.idleLockMinutes),
            win.idleScreenOffEnabled ? "true" : "false",
            String(win.idleScreenOffMinutes),
            win.idleSuspendEnabled ? "true" : "false",
            String(win.idleSuspendMinutes)
        ]);
    }

    function resetIdleSettings() {
        win.idleLockEnabled = true;
        win.idleLockMinutes = 5;
        win.idleScreenOffEnabled = true;
        win.idleScreenOffMinutes = 10;
        win.idleSuspendEnabled = true;
        win.idleSuspendMinutes = 15;
        win.saveAndApplyIdle();
    }

    // --- Tree Node component (expandable/collapsible with branch guide) ---
    component TreeNode: ColumnLayout {
        id: node
        property string label: ""
        property string icon: ""
        property string meta: ""
        property bool expanded: true
        property bool showGuide: true
        signal headerClicked()
        default property alias content: childColumn.data

        Layout.fillWidth: true
        spacing: 4

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 30
            radius: 6
            color: headerArea.containsMouse ? Theme.surface : "transparent"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 6
                anchors.rightMargin: 8
                spacing: 6

                Text {
                    text: node.expanded ? "▾" : "▸"
                    color: Theme.primary
                    font.family: Theme.font
                    font.pixelSize: 12
                    Layout.preferredWidth: 12
                    horizontalAlignment: Text.AlignHCenter
                }

                Text {
                    visible: node.icon !== ""
                    text: node.icon
                    color: Theme.primary
                    font.family: Theme.font
                    font.pixelSize: 13
                }

                Text {
                    text: node.label
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.bold: true
                    Layout.fillWidth: true
                }

                Text {
                    visible: node.meta !== ""
                    text: node.meta
                    color: Theme.muted
                    font.family: Theme.font
                    font.pixelSize: 10
                }
            }

            MouseArea {
                id: headerArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: node.headerClicked()
            }
        }

        RowLayout {
            visible: node.expanded
            Layout.fillWidth: true
            Layout.leftMargin: 12
            spacing: 10

            // Vertical connector line for tree branches
            Rectangle {
                visible: node.showGuide
                Layout.fillHeight: true
                implicitWidth: 1
                color: Theme.surface
            }

            ColumnLayout {
                id: childColumn
                Layout.fillWidth: true
                Layout.topMargin: 2
                Layout.bottomMargin: 6
                spacing: 8
            }
        }
    }

    // --- ON/OFF Toggle Row component ---
    component ToggleRow: RowLayout {
        id: tRow
        property string label: ""
        property bool checked: false
        signal toggled()

        Layout.fillWidth: true
        spacing: 8

        Text {
            text: tRow.label
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: 12
            Layout.fillWidth: true
        }

        Rectangle {
            implicitWidth: 60
            implicitHeight: 24
            radius: 6
            color: tRow.checked ? Theme.primary : Theme.surface

            Text {
                anchors.centerIn: parent
                text: tRow.checked ? "ON" : "OFF"
                color: tRow.checked ? Theme.bg : Theme.muted
                font.family: Theme.font
                font.pixelSize: 10
                font.bold: tRow.checked
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: tRow.toggled()
            }
        }
    }

    // --- Minutes stepper row component ---
    component MinutesRow: RowLayout {
        id: mRow
        property string label: ""
        property int value: 5
        property int minValue: 1
        property int maxValue: 180
        property bool enabledRow: true
        signal valueEdited(int newValue)

        Layout.fillWidth: true
        spacing: 6
        opacity: enabledRow ? 1.0 : 0.45

        readonly property bool canDec: enabledRow && value > minValue
        readonly property bool canInc: enabledRow && value < maxValue

        Text {
            text: mRow.label
            color: Theme.muted
            font.family: Theme.font
            font.pixelSize: 11
            Layout.fillWidth: true
        }

        Rectangle {
            implicitWidth: 26
            implicitHeight: 22
            radius: 6
            color: Theme.surface
            opacity: mRow.canDec ? 1.0 : 0.4
            Text {
                anchors.centerIn: parent
                text: "-"
                color: mRow.canDec ? Theme.fg : Theme.muted
                font.family: Theme.font
                font.pixelSize: 13
            }
            MouseArea {
                anchors.fill: parent
                enabled: mRow.canDec
                cursorShape: mRow.canDec ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: mRow.valueEdited(Math.max(mRow.minValue, mRow.value - (mRow.value > 10 ? 5 : 1)))
            }
        }

        Text {
            text: mRow.value + " min"
            color: Theme.primary
            font.family: Theme.font
            font.pixelSize: 11
            Layout.preferredWidth: 48
            horizontalAlignment: Text.AlignHCenter
        }

        Rectangle {
            implicitWidth: 26
            implicitHeight: 22
            radius: 6
            color: Theme.surface
            opacity: mRow.canInc ? 1.0 : 0.4
            Text {
                anchors.centerIn: parent
                text: "+"
                color: mRow.canInc ? Theme.fg : Theme.muted
                font.family: Theme.font
                font.pixelSize: 13
            }
            MouseArea {
                anchors.fill: parent
                enabled: mRow.canInc
                cursorShape: mRow.canInc ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: mRow.valueEdited(Math.min(mRow.maxValue, mRow.value + (mRow.value >= 10 ? 5 : 1)))
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 12

        // --- Header ---
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    text: "MinimalDots Settings"
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: 15
                    font.bold: true
                }

                Text {
                    text: "settings.json (tree)"
                    color: Theme.muted
                    font.family: Theme.font
                    font.pixelSize: 10
                }
            }

            // Expand / Collapse all nodes button
            Rectangle {
                implicitWidth: 26
                implicitHeight: 26
                radius: 6
                color: Theme.surface

                Text {
                    anchors.centerIn: parent
                    text: "󰘕"
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: 12
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const anyCollapsed = !(win.barExpanded && win.hugExpanded && win.modulesExpanded && win.clockExpanded && win.dateExpanded && win.musicExpanded && win.wifiExpanded && win.bluetoothExpanded && win.batteryExpanded && win.muslimtifyExpanded && win.idleExpanded && win.actionsExpanded);
                        win.barExpanded = anyCollapsed;
                        win.hugExpanded = anyCollapsed;
                        win.modulesExpanded = anyCollapsed;
                        win.clockExpanded = anyCollapsed;
                        win.dateExpanded = anyCollapsed;
                        win.musicExpanded = anyCollapsed;
                        win.wifiExpanded = anyCollapsed;
                        win.bluetoothExpanded = anyCollapsed;
                        win.batteryExpanded = anyCollapsed;
                        win.muslimtifyExpanded = anyCollapsed;
                        win.idleExpanded = anyCollapsed;
                        win.actionsExpanded = anyCollapsed;
                    }
                }
            }

            // Close button
            Rectangle {
                implicitWidth: 26
                implicitHeight: 26
                radius: 6
                color: Theme.surface

                Text {
                    anchors.centerIn: parent
                    text: "✕"
                    color: Theme.fg
                    font.pixelSize: 11
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: win.isOpen = false
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.surface
        }

        // --- Scrollable Tree Config Area ---
        Flickable {
            id: treeScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: treeRoot.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: treeRoot
                width: treeScroll.width
                spacing: 4

                // === Root Node: config ===
                TreeNode {
                    label: "minimaldots"
                    icon: "󰒓"
                    meta: "config"
                    expanded: true

                    // --- Node: bar ---
                    TreeNode {
                        label: "bar"
                        icon: "󱂬"
                        meta: Theme.barThickness + "px · " + Theme.barPosition + " · " + (Theme.floating ? "floating" : "dock")
                        expanded: win.barExpanded
                        onHeaderClicked: win.barExpanded = !win.barExpanded

                        // Bar size (Height / Width)
                        RowLayout {
                            id: barSizeRow
                            Layout.fillWidth: true
                            spacing: 6

                            readonly property bool canDecrease: Theme.barThickness > Theme.minBarThickness
                            readonly property bool canIncrease: Theme.barThickness < Theme.maxBarThickness

                            Text {
                                text: Theme.isVertical ? ("Width (min " + Theme.minBarThickness + " px)") : "Bar Height"
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: 12
                                Layout.fillWidth: true
                            }

                            Rectangle {
                                implicitWidth: 26
                                implicitHeight: 24
                                radius: 6
                                color: Theme.surface
                                opacity: barSizeRow.canDecrease ? 1.0 : 0.4
                                Text {
                                    anchors.centerIn: parent
                                    text: "-"
                                    color: barSizeRow.canDecrease ? Theme.fg : Theme.muted
                                    font.family: Theme.font
                                    font.pixelSize: 14
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    enabled: barSizeRow.canDecrease
                                    cursorShape: barSizeRow.canDecrease ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: {
                                        Theme.barHeight = Math.max(Theme.minBarThickness, Theme.barThickness - 2);
                                        Theme.saveSettings();
                                    }
                                }
                            }

                            Text {
                                text: Theme.barThickness + " px"
                                color: Theme.primary
                                font.family: Theme.font
                                font.pixelSize: 11
                                Layout.preferredWidth: 44
                                horizontalAlignment: Text.AlignHCenter
                            }

                            Rectangle {
                                implicitWidth: 26
                                implicitHeight: 24
                                radius: 6
                                color: Theme.surface
                                opacity: barSizeRow.canIncrease ? 1.0 : 0.4
                                Text {
                                    anchors.centerIn: parent
                                    text: "+"
                                    color: barSizeRow.canIncrease ? Theme.fg : Theme.muted
                                    font.family: Theme.font
                                    font.pixelSize: 14
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    enabled: barSizeRow.canIncrease
                                    cursorShape: barSizeRow.canIncrease ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: {
                                        Theme.barHeight = Math.min(Theme.maxBarThickness, Theme.barThickness + 2);
                                        Theme.saveSettings();
                                    }
                                }
                            }
                        }

                        // Bar position
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                text: "Position"
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: 12
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 5

                                Repeater {
                                    model: [
                                        { id: "top", label: "Top" },
                                        { id: "bottom", label: "Bottom" },
                                        { id: "left", label: "Left" },
                                        { id: "right", label: "Right" }
                                    ]

                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool active: Theme.barPosition === modelData.id

                                        Layout.fillWidth: true
                                        implicitHeight: 26
                                        radius: 6
                                        color: active ? Theme.primary : Theme.surface

                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            color: active ? Theme.bg : Theme.fg
                                            font.family: Theme.font
                                            font.pixelSize: 11
                                            font.bold: active
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Theme.barPosition = modelData.id;
                                                Theme.saveSettings();
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Bar Mode (Floating / Docked)
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                text: "Mode"
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: 12
                                Layout.fillWidth: true
                            }

                            Rectangle {
                                implicitWidth: 76
                                implicitHeight: 26
                                radius: 6
                                color: Theme.floating ? Theme.primary : Theme.surface
                                Text {
                                    anchors.centerIn: parent
                                    text: "Floating"
                                    color: Theme.floating ? Theme.bg : Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: 11
                                    font.bold: Theme.floating
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Theme.floating = true;
                                        Theme.saveSettings();
                                    }
                                }
                            }

                            Rectangle {
                                implicitWidth: 76
                                implicitHeight: 26
                                radius: 6
                                color: !Theme.floating ? Theme.primary : Theme.surface
                                Text {
                                    anchors.centerIn: parent
                                    text: "Docked"
                                    color: !Theme.floating ? Theme.bg : Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: 11
                                    font.bold: !Theme.floating
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Theme.floating = false;
                                        Theme.saveSettings();
                                    }
                                }
                            }
                        }
                    }

                    // --- Node: hug ---
                    TreeNode {
                        label: "hug"
                        icon: "󰹑"
                        meta: Theme.hug ? "ON" : "OFF"
                        expanded: win.hugExpanded
                        onHeaderClicked: win.hugExpanded = !win.hugExpanded

                        ToggleRow {
                            label: "Screen Hug"
                            checked: Theme.hug
                            onToggled: {
                                Theme.hug = !Theme.hug;
                                Theme.saveSettings();
                            }
                        }
                    }

                    // --- Node: modules ---
                    TreeNode {
                        label: "modules"
                        icon: "󰏗"
                        meta: "7 modules"
                        expanded: win.modulesExpanded
                        onHeaderClicked: win.modulesExpanded = !win.modulesExpanded

                        // Sub-node: clock
                        TreeNode {
                            label: "clock"
                            icon: "󰥔"
                            meta: Theme.showClock ? "ON" : "OFF"
                            expanded: win.clockExpanded
                            onHeaderClicked: win.clockExpanded = !win.clockExpanded

                            ToggleRow {
                                label: "Show clock"
                                checked: Theme.showClock
                                onToggled: {
                                    Theme.showClock = !Theme.showClock;
                                    Theme.saveSettings();
                                }
                            }
                        }

                        // Sub-node: date
                        TreeNode {
                            label: "date"
                            icon: "󰃭"
                            meta: Theme.showDate ? "ON" : "OFF"
                            expanded: win.dateExpanded
                            onHeaderClicked: win.dateExpanded = !win.dateExpanded

                            ToggleRow {
                                label: "Show date/day"
                                checked: Theme.showDate
                                onToggled: {
                                    Theme.showDate = !Theme.showDate;
                                    Theme.saveSettings();
                                }
                            }
                        }

                        // Sub-node: music
                        TreeNode {
                            label: "music"
                            icon: "󰎆"
                            meta: Theme.showMusic ? "ON" : "OFF"
                            expanded: win.musicExpanded
                            onHeaderClicked: win.musicExpanded = !win.musicExpanded

                            ToggleRow {
                                label: "Show music widget"
                                checked: Theme.showMusic
                                onToggled: {
                                    Theme.showMusic = !Theme.showMusic;
                                    Theme.saveSettings();
                                }
                            }

                            ToggleRow {
                                label: "Show album art"
                                checked: Theme.showMusicCover
                                onToggled: {
                                    Theme.showMusicCover = !Theme.showMusicCover;
                                    Theme.saveSettings();
                                }
                            }

                            ToggleRow {
                                label: "Show elapsed time"
                                checked: Theme.showMusicTime
                                onToggled: {
                                    Theme.showMusicTime = !Theme.showMusicTime;
                                    Theme.saveSettings();
                                }
                            }

                            ToggleRow {
                                label: "Show playback controls"
                                checked: Theme.showMusicControls
                                onToggled: {
                                    Theme.showMusicControls = !Theme.showMusicControls;
                                    Theme.saveSettings();
                                }
                            }

                            ToggleRow {
                                label: "Album art glow"
                                checked: Theme.musicGlow
                                onToggled: {
                                    Theme.musicGlow = !Theme.musicGlow;
                                    Theme.saveSettings();
                                }
                            }
                        }

                        // Sub-node: wifi
                        TreeNode {
                            label: "wifi"
                            icon: "󰤨"
                            meta: Theme.showWifi ? "ON" : "OFF"
                            expanded: win.wifiExpanded
                            onHeaderClicked: win.wifiExpanded = !win.wifiExpanded

                            ToggleRow {
                                label: "Show indicator"
                                checked: Theme.showWifi
                                onToggled: {
                                    Theme.showWifi = !Theme.showWifi;
                                    Theme.saveSettings();
                                }
                            }

                            ToggleRow {
                                label: "Show label"
                                checked: Theme.showWifiLabel
                                onToggled: {
                                    Theme.showWifiLabel = !Theme.showWifiLabel;
                                    Theme.saveSettings();
                                }
                            }
                        }

                        // Sub-node: bluetooth
                        TreeNode {
                            label: "bluetooth"
                            icon: "󰂯"
                            meta: Theme.showBluetooth ? "ON" : "OFF"
                            expanded: win.bluetoothExpanded
                            onHeaderClicked: win.bluetoothExpanded = !win.bluetoothExpanded

                            ToggleRow {
                                label: "Show indicator"
                                checked: Theme.showBluetooth
                                onToggled: {
                                    Theme.showBluetooth = !Theme.showBluetooth;
                                    Theme.saveSettings();
                                }
                            }

                            ToggleRow {
                                label: "Show label"
                                checked: Theme.showBluetoothLabel
                                onToggled: {
                                    Theme.showBluetoothLabel = !Theme.showBluetoothLabel;
                                    Theme.saveSettings();
                                }
                            }
                        }

                        // Sub-node: battery
                        TreeNode {
                            label: "battery"
                            icon: "󰁹"
                            meta: Theme.showBattery ? "ON" : "OFF"
                            expanded: win.batteryExpanded
                            onHeaderClicked: win.batteryExpanded = !win.batteryExpanded

                            ToggleRow {
                                label: "Show indicator"
                                checked: Theme.showBattery
                                onToggled: {
                                    Theme.showBattery = !Theme.showBattery;
                                    Theme.saveSettings();
                                }
                            }

                            ToggleRow {
                                label: "Show label"
                                checked: Theme.showBatteryLabel
                                onToggled: {
                                    Theme.showBatteryLabel = !Theme.showBatteryLabel;
                                    Theme.saveSettings();
                                }
                            }

                            ToggleRow {
                                label: "Warning < " + Theme.batteryLowThreshold + "%"
                                checked: Theme.batteryLowWarning
                                onToggled: {
                                    Theme.batteryLowWarning = !Theme.batteryLowWarning;
                                    Theme.saveSettings();
                                }
                            }
                        }

                        // Sub-node: muslimtify
                        TreeNode {
                            label: "muslimtify"
                            icon: "󱠧"
                            meta: Theme.showMuslimtify ? "ON" : "OFF"
                            expanded: win.muslimtifyExpanded
                            onHeaderClicked: win.muslimtifyExpanded = !win.muslimtifyExpanded

                            ToggleRow {
                                label: "Show prayer times"
                                checked: Theme.showMuslimtify
                                onToggled: {
                                    Theme.showMuslimtify = !Theme.showMuslimtify;
                                    Theme.saveSettings();
                                }
                            }
                        }
                    }

                    // --- Node: idle (auto-lock / screen-off / auto-suspend) ---
                    TreeNode {
                        label: "idle"
                        icon: "󰒲"
                        meta: {
                            const parts = [];
                            if (win.idleLockEnabled) parts.push("L:" + win.idleLockMinutes + "m");
                            if (win.idleScreenOffEnabled) parts.push("S:" + win.idleScreenOffMinutes + "m");
                            if (win.idleSuspendEnabled) parts.push("Z:" + win.idleSuspendMinutes + "m");
                            return parts.length > 0 ? parts.join(" · ") : "OFF";
                        }
                        expanded: win.idleExpanded
                        onHeaderClicked: win.idleExpanded = !win.idleExpanded

                        ToggleRow {
                            label: "Auto Lock"
                            checked: win.idleLockEnabled
                            onToggled: {
                                win.idleLockEnabled = !win.idleLockEnabled;
                                win.saveAndApplyIdle();
                            }
                        }

                        MinutesRow {
                            label: "Lock after"
                            value: win.idleLockMinutes
                            enabledRow: win.idleLockEnabled
                            onValueEdited: newValue => {
                                win.idleLockMinutes = newValue;
                                win.saveAndApplyIdle();
                            }
                        }

                        ToggleRow {
                            label: "Screen Off (DPMS)"
                            checked: win.idleScreenOffEnabled
                            onToggled: {
                                win.idleScreenOffEnabled = !win.idleScreenOffEnabled;
                                win.saveAndApplyIdle();
                            }
                        }

                        MinutesRow {
                            label: "Screen off after"
                            value: win.idleScreenOffMinutes
                            enabledRow: win.idleScreenOffEnabled
                            onValueEdited: newValue => {
                                win.idleScreenOffMinutes = newValue;
                                win.saveAndApplyIdle();
                            }
                        }

                        ToggleRow {
                            label: "Auto Suspend"
                            checked: win.idleSuspendEnabled
                            onToggled: {
                                win.idleSuspendEnabled = !win.idleSuspendEnabled;
                                win.saveAndApplyIdle();
                            }
                        }

                        MinutesRow {
                            label: "Suspend after"
                            value: win.idleSuspendMinutes
                            enabledRow: win.idleSuspendEnabled
                            onValueEdited: newValue => {
                                win.idleSuspendMinutes = newValue;
                                win.saveAndApplyIdle();
                            }
                        }
                    }

                    // --- Node: actions ---
                    TreeNode {
                        label: "actions"
                        icon: "󰌌"
                        meta: "utilities"
                        expanded: win.actionsExpanded
                        onHeaderClicked: win.actionsExpanded = !win.actionsExpanded

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 30
                                radius: 6
                                color: Theme.surface
                                Text {
                                    anchors.centerIn: parent
                                    text: "Open Config"
                                    color: Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: 11
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["nautilus", Quickshell.env("HOME") + "/.config"])
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 30
                                radius: 6
                                color: Theme.surface
                                Text {
                                    anchors.centerIn: parent
                                    text: "Reload Hyprland"
                                    color: Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: 11
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["hyprctl", "reload"])
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 30
                            radius: 6
                            color: aboutBtnArea.containsMouse ? Theme.primary : Theme.surface

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 6

                                Text {
                                    text: "󰋽"
                                    color: aboutBtnArea.containsMouse ? Theme.bg : Theme.primary
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                }

                                Text {
                                    text: "About MinimalDots"
                                    color: aboutBtnArea.containsMouse ? Theme.bg : Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: 11
                                }
                            }

                            MouseArea {
                                id: aboutBtnArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.aboutRequested()
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: hyprmodCol.implicitHeight + 16
            radius: 6
            color: Theme.surface

            ColumnLayout {
                id: hyprmodCol
                anchors.fill: parent
                anchors.margins: 8
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: "Recommended: install Hyprmod"
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: 11
                    wrapMode: Text.WordWrap
                }

                Text {
                    Layout.fillWidth: true
                    text: "https://github.com/BlueManCZ/hyprmod"
                    color: Theme.primary
                    font.family: Theme.font
                    font.pixelSize: 10
                    font.underline: hyprmodLinkArea.containsMouse
                    elide: Text.ElideRight

                    MouseArea {
                        id: hyprmodLinkArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Quickshell.execDetached(["xdg-open", "https://github.com/BlueManCZ/hyprmod"])
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.surface
        }

        // --- Global Reset Button ---
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 34
            radius: 8
            color: Theme.surface
            border.color: Theme.muted
            border.width: 1

            Text {
                anchors.centerIn: parent
                text: "Reset All to Defaults"
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: 12
                font.bold: true
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Theme.resetSettings();
                    win.resetIdleSettings();
                }
            }
        }
    }
}
