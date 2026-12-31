import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "components"
import "plugins/muslimtify" as Muslimtify


ShellRoot {
    Settings {
        id: settingsWindow
        onAboutRequested: aboutWindow.isOpen = true
    }

    About {
        id: aboutWindow
    }

    NotifCenter {
        id: notifCenter
    }

    MusicCenter {
        id: musicCenter
    }

    Muslimtify.Service {
        id: muslimtifyService
    }

    Muslimtify.Panel {
        id: muslimtifyPanel
        service: muslimtifyService
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: bar
            required property var modelData
            screen: modelData
            WlrLayershell.namespace: "quickshell"
            exclusiveZone: Theme.barThickness + Theme.marginTop

            anchors {
                top: Theme.barPosition !== "bottom"
                bottom: Theme.barPosition !== "top"
                left: Theme.barPosition !== "right"
                right: Theme.barPosition !== "left"
            }

            margins {
                top: Theme.barPosition === "bottom" ? 0 : (Theme.isVertical ? Theme.marginSide : Theme.marginTop)
                bottom: Theme.barPosition === "top" ? 0 : (Theme.isVertical ? Theme.marginSide : Theme.marginTop)
                left: Theme.barPosition === "right" ? 0 : (Theme.isVertical ? Theme.marginTop : Theme.marginSide)
                right: Theme.barPosition === "left" ? 0 : (Theme.isVertical ? Theme.marginTop : Theme.marginSide)
            }

            // Fixed bar size so the Wayland surface never resizes or glitches when notifications appear/disappear
            implicitWidth: Theme.barThickness
            implicitHeight: Theme.barThickness
            color: "transparent"

            // Semi-transparent background so Hyprland blur shows through cleanly
            Rectangle {
                id: barBg
                anchors.fill: parent
                color: Theme.barBgColor
                radius: Theme.radius
                border.color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.08)
                border.width: Theme.floating ? 1 : 0

                // --- CENTER: Clock (right-aligned to center), Dot / Music (true center), Date/Day (left-aligned from center) ---
                Item {
                    id: centerCluster
                    property date now: new Date()
                    property bool showDay: false

                    anchors.fill: parent
                    opacity: notifCenter.active ? 0.0 : 1.0
                    visible: opacity > 0.01 && (Theme.showClock || Theme.showDate || Theme.showMusic)
                    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                    Timer {
                        interval: 1000
                        running: true
                        repeat: true
                        onTriggered: centerCluster.now = new Date()
                    }

                    // Horizontal mode (Top / Bottom)
                    Item {
                        id: centerHoriz
                        visible: !Theme.isVertical
                        anchors.fill: parent

                        // True center pivot: separator dot or music widget stays strictly centered in the bar
                        Item {
                            id: centerPivotH
                            anchors.centerIn: parent
                            readonly property bool dotNeeded: Theme.showClock && Theme.showDate
                            readonly property real sepFactor: Math.max(0.0, 1.0 - musicHoriz.progress)
                            readonly property real dotWidth: (dotNeeded && sepFactor > 0.01) ? (sepDotH.implicitWidth * sepFactor) : 0
                            readonly property real musicWidth: musicHoriz.shown ? musicHoriz.width : 0
                            width: Math.max(dotWidth, musicWidth)
                            height: Math.max(sepDotH.implicitHeight, musicHoriz.height)

                            Text {
                                id: sepDotH
                                anchors.centerIn: parent
                                visible: centerPivotH.dotNeeded && centerPivotH.sepFactor > 0.01
                                text: "•"
                                color: Theme.muted
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                font.bold: true
                                opacity: centerPivotH.sepFactor
                            }

                            MusicWidget {
                                id: musicHoriz
                                anchors.centerIn: parent
                                controller: musicCenter
                                vertical: false
                                enabledModule: Theme.showMusic
                            }
                        }

                        // Left of dot: right-aligned against the left edge of the center pivot
                        ClockModule {
                            id: clockHoriz
                            visible: Theme.showClock
                            anchors.right: centerPivotH.left
                            anchors.rightMargin: (centerPivotH.width > 0 || Theme.showDate) ? 8 : 0
                            anchors.verticalCenter: parent.verticalCenter
                            horizontalAlignment: Text.AlignRight
                            vertical: false
                            now: centerCluster.now
                        }

                        // Right of dot: left-aligned against the right edge of the center pivot
                        DateModule {
                            id: dateHoriz
                            visible: Theme.showDate
                            anchors.left: centerPivotH.right
                            anchors.leftMargin: (centerPivotH.width > 0 || Theme.showClock) ? 8 : 0
                            anchors.verticalCenter: parent.verticalCenter
                            horizontalAlignment: Text.AlignLeft
                            vertical: false
                            showDay: centerCluster.showDay
                            interactive: !notifCenter.active
                            now: centerCluster.now
                            onShowDayChanged: centerCluster.showDay = showDay
                        }
                    }

                    // Vertical mode (Left / Right)
                    Item {
                        id: centerVert
                        visible: Theme.isVertical
                        anchors.fill: parent

                        // True center pivot for vertical mode
                        Item {
                            id: centerPivotV
                            anchors.centerIn: parent
                            readonly property bool dotNeeded: Theme.showClock && Theme.showDate
                            readonly property real sepFactor: Math.max(0.0, 1.0 - musicVert.progress)
                            readonly property real dotHeight: (dotNeeded && sepFactor > 0.01) ? (sepDotV.implicitHeight * sepFactor) : 0
                            readonly property real musicHeight: musicVert.shown ? musicVert.height : 0
                            width: Math.max(sepDotV.implicitWidth, musicVert.width)
                            height: Math.max(dotHeight, musicHeight)

                            Text {
                                id: sepDotV
                                anchors.centerIn: parent
                                visible: centerPivotV.dotNeeded && centerPivotV.sepFactor > 0.01
                                text: "•"
                                color: Theme.muted
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 2
                                font.bold: true
                                opacity: centerPivotV.sepFactor
                            }

                            MusicWidget {
                                id: musicVert
                                anchors.centerIn: parent
                                controller: musicCenter
                                vertical: true
                                enabledModule: Theme.showMusic
                            }
                        }

                        // Above dot: bottom-aligned against the top edge of the center pivot
                        ClockModule {
                            id: clockVert
                            visible: Theme.showClock
                            anchors.bottom: centerPivotV.top
                            anchors.bottomMargin: (centerPivotV.height > 0 || Theme.showDate) ? 6 : 0
                            anchors.horizontalCenter: parent.horizontalCenter
                            vertical: true
                            now: centerCluster.now
                        }

                        // Below dot: top-aligned against the bottom edge of the center pivot
                        DateModule {
                            id: dateVert
                            visible: Theme.showDate
                            anchors.top: centerPivotV.bottom
                            anchors.topMargin: (centerPivotV.height > 0 || Theme.showClock) ? 6 : 0
                            anchors.horizontalCenter: parent.horizontalCenter
                            vertical: true
                            showDay: centerCluster.showDay
                            interactive: !notifCenter.active
                            now: centerCluster.now
                            onShowDayChanged: centerCluster.showDay = showDay
                        }
                    }
                }

                Item {
                    id: notifHeader
                    anchors.centerIn: parent
                    opacity: notifCenter.active ? 1.0 : 0.0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    implicitWidth: Theme.isVertical ? barBg.width : Math.min(notifHeaderRow.implicitWidth, 260)
                    implicitHeight: Theme.isVertical ? 28 : barBg.height

                    RowLayout {
                        id: notifHeaderRow
                        anchors.centerIn: parent
                        spacing: 6

                        Rectangle {
                            id: notifHeaderDot
                            implicitWidth: Theme.isVertical ? 8 : 6
                            implicitHeight: Theme.isVertical ? 8 : 6
                            radius: Theme.isVertical ? 4 : 3
                            color: notifCenter.isCritical
                                ? Theme.danger
                                : (notifCenter.isLow ? Theme.muted : Theme.primary)
                            property real pulseVal: 1.0
                            opacity: (notifCenter.active && notifCenter.isCritical) ? pulseVal : 1.0

                            SequentialAnimation {
                                running: notifCenter.active && notifCenter.isCritical
                                loops: Animation.Infinite
                                onRunningChanged: if (!running) notifHeaderDot.pulseVal = 1.0

                                NumberAnimation {
                                    target: notifHeaderDot
                                    property: "pulseVal"
                                    to: 0.35
                                    duration: 650
                                    easing.type: Easing.InOutSine
                                }
                                NumberAnimation {
                                    target: notifHeaderDot
                                    property: "pulseVal"
                                    to: 1.0
                                    duration: 650
                                    easing.type: Easing.InOutSine
                                }
                            }
                        }

                        Image {
                            visible: !Theme.isVertical && notifCenter.resolvedAppIcon !== "" && status === Image.Ready
                            source: notifCenter.resolvedAppIcon
                            Layout.preferredWidth: 14
                            Layout.preferredHeight: 14
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            smooth: true
                            sourceSize.width: 28
                            sourceSize.height: 28
                        }

                        Text {
                            visible: !Theme.isVertical
                            text: notifCenter.summary
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                            font.bold: true
                            elide: Text.ElideRight
                            Layout.maximumWidth: 196
                        }

                        Rectangle {
                            visible: !Theme.isVertical && notifCenter.queuedCount > 0
                            implicitWidth: headerQueueText.implicitWidth + 8
                            implicitHeight: 15
                            radius: 7.5
                            color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.2)

                            Text {
                                id: headerQueueText
                                anchors.centerIn: parent
                                text: "+" + notifCenter.queuedCount
                                color: Theme.primary
                                font.family: Theme.font
                                font.pixelSize: 9
                                font.bold: true
                            }
                        }
                    }

                    MouseArea {
                        id: notifHeaderArea
                        anchors.fill: parent
                        enabled: notifCenter.active
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor

                        property bool _trackedHover: false

                        onContainsMouseChanged: {
                            if (containsMouse && enabled && !_trackedHover) {
                                _trackedHover = true;
                                notifCenter.adjustHover(1);
                            } else if ((!containsMouse || !enabled) && _trackedHover) {
                                _trackedHover = false;
                                notifCenter.adjustHover(-1);
                            }
                        }

                        onEnabledChanged: {
                            if (!enabled && _trackedHover) {
                                _trackedHover = false;
                                notifCenter.adjustHover(-1);
                            }
                        }

                        Component.onDestruction: {
                            if (_trackedHover) {
                                _trackedHover = false;
                                notifCenter.adjustHover(-1);
                            }
                        }

                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                notifCenter.dismiss();
                            } else {
                                notifCenter.toggleExpanded();
                            }
                        }
                    }
                }

                // --- START (Left/Top) & END (Right/Bottom) ---
                GridLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.isVertical ? 0 : 12
                    anchors.rightMargin: Theme.isVertical ? 0 : 12
                    anchors.topMargin: Theme.isVertical ? 10 : 0
                    anchors.bottomMargin: Theme.isVertical ? 10 : 0
                    flow: Theme.isVertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
                    columnSpacing: Theme.isVertical ? 0 : 10
                    rowSpacing: Theme.isVertical ? 10 : 0

                    // --- START: Fuzzel button + Dynamic Workspaces + Muslimtify ---
                    GridLayout {
                        id: startBar
                        Layout.alignment: Qt.AlignCenter
                        flow: Theme.isVertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
                        columnSpacing: Theme.isVertical ? 0 : 6
                        rowSpacing: Theme.isVertical ? 8 : 0

                        readonly property real startMargin: Theme.isVertical ? 10 : 12
                        readonly property real itemGap: Theme.isVertical ? 8 : 6
                        readonly property real centerGap: Theme.isVertical ? 10 : 12

                        // Start edge of the center obstacle (or rightBar when center is completely hidden).
                        // Uses implicitWidth/Height for rightBar to avoid any GridLayout binding loop.
                        readonly property real centerStartEdge: {
                            if (notifCenter.active) {
                                return (Theme.isVertical ? notifHeader.y : notifHeader.x) - centerGap;
                            }
                            if (!centerCluster.visible) {
                                return Theme.isVertical
                                    ? (barBg.height - startMargin - rightBar.implicitHeight - centerGap)
                                    : (barBg.width - startMargin - rightBar.implicitWidth - centerGap);
                            }
                            if (Theme.isVertical) {
                                let edge = barBg.height;
                                if (clockVert.visible) edge = Math.min(edge, clockVert.y);
                                if (centerPivotV.height > 0) edge = Math.min(edge, centerPivotV.y);
                                if (dateVert.visible) edge = Math.min(edge, dateVert.y);
                                return edge - centerGap;
                            }
                            let edge = barBg.width;
                            if (clockHoriz.visible) edge = Math.min(edge, clockHoriz.x);
                            if (centerPivotH.width > 0) edge = Math.min(edge, centerPivotH.x);
                            if (dateHoriz.visible) edge = Math.min(edge, dateHoriz.x);
                            return edge - centerGap;
                        }

                        readonly property real fixedExtent: startMargin
                            + (Theme.isVertical ? launcherBtn.implicitHeight : launcherBtn.implicitWidth)
                            + itemGap
                            + (muslimtifyWidget.visible
                                ? ((Theme.isVertical ? muslimtifyWidget.implicitHeight : muslimtifyWidget.implicitWidth) + itemGap)
                                : 0)

                        readonly property real maxWorkspacesExtent: Math.max(0, centerStartEdge - fixedExtent)

                        Rectangle {
                            id: launcherBtn
                            Layout.alignment: Qt.AlignCenter
                            implicitWidth: 24
                            implicitHeight: 22
                            radius: 6
                            color: Theme.surface

                            Text {
                                anchors.centerIn: parent
                                text: "󰣇"
                                color: Theme.primary
                                font.family: Theme.font
                                font.pixelSize: 13
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached(["fuzzel"])
                            }
                        }

                        Workspaces {
                            visible: startBar.maxWorkspacesExtent >= 18
                            Layout.alignment: Qt.AlignCenter
                            vertical: Theme.isVertical
                            maxExtent: startBar.maxWorkspacesExtent
                        }

                        Muslimtify.Widget {
                            id: muslimtifyWidget
                            visible: Theme.showMuslimtify
                            Layout.alignment: Qt.AlignCenter
                            service: muslimtifyService
                            vertical: Theme.isVertical
                            panelOpen: muslimtifyPanel.open
                            onToggleRequested: muslimtifyPanel.toggle()
                        }
                    }

                    Item {
                        Layout.fillWidth: !Theme.isVertical
                        Layout.fillHeight: Theme.isVertical
                    }

                    // --- END: Wi-Fi, Bluetooth, Battery, Volume, Settings, Power ---
                    GridLayout {
                        id: rightBar
                        Layout.alignment: Qt.AlignCenter
                        flow: Theme.isVertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
                        columnSpacing: Theme.isVertical ? 0 : 12
                        rowSpacing: Theme.isVertical ? 12 : 0

                        property string batteryPercent: "--%"
                        property string batteryIcon: "󰁹"
                        property int batteryValue: 100
                        property bool batteryCharging: false
                        property bool batteryLowNotified: false
                        readonly property bool isBatteryLow: Theme.batteryLowWarning && !batteryCharging && batteryValue < Theme.batteryLowThreshold
                        property string wifiStatus: "Off"
                        property string wifiIcon: "󰤮"
                        property string btStatus: "Off"
                        property string btIcon: "󰂲"
                        property int updateCount: 0
                        readonly property bool updateAvailable: updateCount > 0

                        // Check battery (automatically reads BAT0 / BAT1)
                        Process {
                            id: batProc
                            command: ["sh", "-c", "cap=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1); stat=$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -n1); echo \"$cap|$stat\""]
                            stdout: SplitParser {
                                onRead: data => {
                                    let parts = data.trim().split("|");
                                    if (parts.length === 2 && parts[0] !== "") {
                                        let cap = parseInt(parts[0]);
                                        let stat = parts[1];
                                        if (isNaN(cap)) return;

                                        rightBar.batteryValue = cap;
                                        rightBar.batteryCharging = (stat === "Charging" || stat === "Full");
                                        rightBar.batteryPercent = cap + "%";

                                        if (stat === "Charging") rightBar.batteryIcon = "󰂄";
                                        else if (cap >= 90) rightBar.batteryIcon = "󰁹";
                                        else if (cap >= 60) rightBar.batteryIcon = "󰂀";
                                        else if (cap >= 30) rightBar.batteryIcon = "󰁽";
                                        else rightBar.batteryIcon = "󰁺";

                                        if (Theme.batteryLowWarning && !rightBar.batteryCharging && cap < Theme.batteryLowThreshold) {
                                            if (!rightBar.batteryLowNotified) {
                                                rightBar.batteryLowNotified = true;
                                                Quickshell.execDetached(["notify-send", "-u", "critical", "Low Battery", "Battery is at " + cap + "%. Please plug in your charger."]);
                                            }
                                        } else if (rightBar.batteryCharging || cap >= Theme.batteryLowThreshold) {
                                            rightBar.batteryLowNotified = false;
                                        }
                                    }
                                }
                            }
                        }

                        // Check Wi-Fi status via nmcli (distinguishes On/disconnected from Off)
                        Process {
                            id: wifiProc
                            command: ["sh", "-c", "command -v nmcli >/dev/null 2>&1 || { echo 'off|'; exit 0; }; radio=$(nmcli radio wifi 2>/dev/null || echo disabled); if [ \"$radio\" != \"enabled\" ]; then echo 'off|'; exit 0; fi; line=$(nmcli -t -f TYPE,STATE,CONNECTION dev 2>/dev/null | awk -F: '$1==\"wifi\" {print $2\"|\"$3; exit}'); if [ -n \"$line\" ]; then echo \"$line\"; else echo 'disconnected|'; fi"]
                            stdout: SplitParser {
                                onRead: data => {
                                    let parts = data.trim().split("|");
                                    if (parts[0] === "connected") {
                                        rightBar.wifiStatus = parts[1] !== "" ? parts[1] : "On";
                                        rightBar.wifiIcon = "󰤨";
                                    } else if (parts[0] === "off") {
                                        rightBar.wifiStatus = "Off";
                                        rightBar.wifiIcon = "󰤮";
                                    } else {
                                        rightBar.wifiStatus = "On";
                                        rightBar.wifiIcon = "󰤯";
                                    }
                                }
                            }
                        }

                        // Check Bluetooth status and connected device battery via bluetoothctl (+ upower fallback)
                        Process {
                            id: btProc
                            command: ["sh", "-c", "command -v bluetoothctl >/dev/null 2>&1 || { echo 'off||'; exit 0; }; info=$(bluetoothctl show 2>/dev/null) || { echo 'off||'; exit 0; }; if printf '%s\\n' \"$info\" | grep -q 'Powered: yes'; then line=$(bluetoothctl devices Connected 2>/dev/null | head -n1); if [ -n \"$line\" ]; then mac=$(printf '%s\\n' \"$line\" | awk '{print $2}'); dev=$(printf '%s\\n' \"$line\" | cut -d' ' -f3-); bat=$(bluetoothctl info \"$mac\" 2>/dev/null | sed -n 's/.*Battery Percentage:.*(\\([0-9][0-9]*\\)).*/\\1/p' | head -n1); if [ -z \"$bat\" ] && command -v upower >/dev/null 2>&1; then mac_us=$(printf '%s' \"$mac\" | tr ':' '_'); path=$(upower -e 2>/dev/null | grep -i \"$mac_us\" | head -n1); [ -n \"$path\" ] && bat=$(upower -i \"$path\" 2>/dev/null | awk '/percentage:/ {gsub(/%/, \"\", $2); print int($2); exit}'); fi; echo \"connected|$dev|$bat\"; else echo 'on||'; fi; else echo 'off||'; fi"]
                            stdout: SplitParser {
                                onRead: data => {
                                    let parts = data.trim().split("|");
                                    if (parts[0] === "connected") {
                                        let dev = parts[1] !== "" ? parts[1] : "On";
                                        let bat = parts.length > 2 ? parts[2] : "";
                                        rightBar.btStatus = bat !== "" ? (dev + " " + bat + "%") : dev;
                                        rightBar.btIcon = "󰂱";
                                    } else if (parts[0] === "on") {
                                        rightBar.btStatus = "On";
                                        rightBar.btIcon = "󰂯";
                                    } else {
                                        rightBar.btStatus = "Off";
                                        rightBar.btIcon = "󰂲";
                                    }
                                }
                            }
                        }

                        // Debounce timers for realtime event streams
                        Timer {
                            id: wifiRefreshTimer
                            interval: 150
                            repeat: false
                            onTriggered: if (!wifiProc.running) wifiProc.running = true
                        }

                        Timer {
                            id: btRefreshTimer
                            interval: 200
                            repeat: false
                            onTriggered: if (!btProc.running) btProc.running = true
                        }

                        // Realtime Wi-Fi state listener via nmcli monitor
                        Process {
                            id: wifiMonitorProc
                            running: true
                            command: ["sh", "-c", "command -v nmcli >/dev/null 2>&1 || exit 0; exec nmcli monitor"]
                            stdout: SplitParser {
                                onRead: _data => wifiRefreshTimer.restart()
                            }
                        }

                        // Realtime Bluetooth state & battery listener via DBus
                        Process {
                            id: btMonitorProc
                            running: true
                            command: ["sh", "-c", "command -v dbus-monitor >/dev/null 2>&1 || exit 0; exec dbus-monitor --system \"type=signal,interface=org.freedesktop.DBus.Properties,member=PropertiesChanged,arg0=org.bluez.Device1\" \"type=signal,interface=org.freedesktop.DBus.Properties,member=PropertiesChanged,arg0=org.bluez.Adapter1\" \"type=signal,interface=org.freedesktop.DBus.Properties,member=PropertiesChanged,arg0=org.bluez.Battery1\""]
                            stdout: SplitParser {
                                onRead: _data => btRefreshTimer.restart()
                            }
                        }

                        // Check MinimalDots updates from Git remote (every 30 minutes)
                        Process {
                            id: updateProc
                            command: ["sh", "-c", "repo=\"$(readlink -f \"$HOME/.config/minimaldots\" 2>/dev/null | sed 's|/\\.config/minimaldots$||')\"; [ -d \"$repo/.git\" ] || repo=\"$HOME/dots/minimaldots\"; [ -d \"$repo/.git\" ] || { echo 0; exit 0; }; git -C \"$repo\" fetch --quiet origin main 2>/dev/null || { echo 0; exit 0; }; git -C \"$repo\" rev-list --count HEAD..origin/main 2>/dev/null || echo 0"]
                            stdout: SplitParser {
                                onRead: data => {
                                    let count = parseInt(data.trim());
                                    rightBar.updateCount = isNaN(count) ? 0 : count;
                                }
                            }
                        }

                        Timer {
                            interval: 1800000
                            running: true
                            repeat: true
                            triggeredOnStart: true
                            onTriggered: updateProc.running = true
                        }

                        // Refresh battery and fallback-sync Wi-Fi/Bluetooth every 5 seconds
                        Timer {
                            interval: 5000
                            running: true
                            repeat: true
                            triggeredOnStart: true
                            onTriggered: {
                                if (!batProc.running) batProc.running = true
                                if (!wifiProc.running) wifiProc.running = true
                                if (!btProc.running) btProc.running = true
                            }
                        }

                        // Wi-Fi indicator
                        Item {
                            visible: Theme.showWifi
                            Layout.alignment: Qt.AlignCenter
                            implicitWidth: wifiRow.implicitWidth
                            implicitHeight: wifiRow.implicitHeight

                            RowLayout {
                                id: wifiRow
                                anchors.centerIn: parent
                                spacing: 4

                                Text {
                                    text: rightBar.wifiIcon
                                    color: rightBar.wifiStatus === "Off" ? Theme.muted : Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                }

                                Text {
                                    visible: !Theme.isVertical && Theme.showWifiLabel
                                    text: rightBar.wifiStatus
                                    color: rightBar.wifiStatus === "Off" ? Theme.muted : Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: 11
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/minimaldots/scripts/wifi-menu.sh"])
                            }
                        }

                        // Bluetooth indicator
                        Item {
                            visible: Theme.showBluetooth
                            Layout.alignment: Qt.AlignCenter
                            implicitWidth: btRow.implicitWidth
                            implicitHeight: btRow.implicitHeight

                            RowLayout {
                                id: btRow
                                anchors.centerIn: parent
                                spacing: 4

                                Text {
                                    text: rightBar.btIcon
                                    color: rightBar.btStatus === "Off" ? Theme.muted : Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                }

                                Text {
                                    visible: !Theme.isVertical && Theme.showBluetoothLabel
                                    text: rightBar.btStatus
                                    color: rightBar.btStatus === "Off" ? Theme.muted : Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: 11
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/minimaldots/scripts/bluetooth-menu.sh"])
                            }
                        }

                        // Battery indicator
                        Item {
                            visible: Theme.showBattery
                            Layout.alignment: Qt.AlignCenter
                            implicitWidth: batteryRow.implicitWidth
                            implicitHeight: batteryRow.implicitHeight

                            GridLayout {
                                id: batteryRow
                                anchors.centerIn: parent
                                flow: Theme.isVertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
                                columnSpacing: Theme.isVertical ? 0 : 4
                                rowSpacing: Theme.isVertical ? 1 : 0

                                Text {
                                    Layout.alignment: Qt.AlignCenter
                                    text: rightBar.batteryIcon
                                    color: rightBar.isBatteryLow ? Theme.danger : Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                }

                                Text {
                                    visible: Theme.showBatteryLabel
                                    Layout.alignment: Qt.AlignCenter
                                    text: rightBar.batteryPercent
                                    color: rightBar.isBatteryLow ? Theme.danger : Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: Theme.isVertical ? 9 : 11
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/minimaldots/scripts/power-profile-menu.sh"])
                            }
                        }

                        // Volume
                        Text {
                            Layout.alignment: Qt.AlignCenter
                            text: "󰕾"
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: 14
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached(["pavucontrol"])
                            }
                        }

                        // Update indicator (visible only when upstream commits are available)
                        Text {
                            visible: rightBar.updateAvailable
                            Layout.alignment: Qt.AlignCenter
                            text: "󰚰"
                            color: Theme.primary
                            font.family: Theme.font
                            font.pixelSize: 14
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -4
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Quickshell.execDetached([
                                        "kitty", "--title", "MinimalDots Script",
                                        "-o", "remember_window_size=no",
                                        "-o", "initial_window_width=1000",
                                        "-o", "initial_window_height=620",
                                        "-e", "bash", "-c",
                                        "repo=\"$(readlink -f \"$HOME/.config/minimaldots\" 2>/dev/null | sed 's|/\\.config/minimaldots$||')\"; [ -f \"$repo/update.sh\" ] || repo=\"$HOME/dots/minimaldots\"; bash \"$repo/update.sh\"; status=$?; echo; read -r -p 'Done (exit '$status'). Press Enter to close...' _"
                                    ]);
                                }
                            }
                        }

                        // Settings
                        Text {
                            Layout.alignment: Qt.AlignCenter
                            text: "󰒓"
                            color: settingsWindow.isOpen ? Theme.primary : Theme.fg
                            font.family: Theme.font
                            font.pixelSize: 14
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -4
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    settingsWindow.isOpen = !settingsWindow.isOpen;
                                    if (settingsWindow.isOpen) {
                                        settingsWindow.screen = bar.modelData;
                                    }
                                }
                            }
                        }

                        // Power
                        Text {
                            Layout.alignment: Qt.AlignCenter
                            text: "󰐥"
                            color: Theme.primary
                            font.family: Theme.font
                            font.pixelSize: 14
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/minimaldots/scripts/power-menu.sh"])
                            }
                        }
                    }
                }
            }
        }
    }

    // Screen frame accessory overlay (Hug): does not shrink windows and is fully click-through
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: hugWin
            required property var modelData
            screen: modelData
            WlrLayershell.namespace: "quickshell"
            WlrLayershell.layer: WlrLayer.Top
            exclusionMode: ExclusionMode.Ignore
            mask: Region {}

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            color: "transparent"
            visible: Theme.hug

            ScreenHug {
                anchors.fill: parent
                barPosition: Theme.barPosition
                barThickness: Theme.barThickness
                floating: Theme.floating
            }
        }
    }

    // Separate window for notification notch so the main bar never resizes or glitches
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: notchWin
            required property var modelData
            screen: modelData
            WlrLayershell.namespace: "quickshell"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: notifCenter.expanded ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            mask: Region {
                x: Math.round(notifDrop.x + notifDrop.interactiveX)
                y: Math.round(notifDrop.y + notifDrop.interactiveY)
                width: Math.max(0, Math.round(notifDrop.interactiveWidth))
                height: Math.max(0, Math.round(notifDrop.interactiveHeight))
            }

            anchors {
                top: Theme.barPosition === "top"
                bottom: Theme.barPosition === "bottom"
                left: Theme.barPosition === "left"
                right: Theme.barPosition === "right"
            }

            // Always flush against the inner edge of the bar regardless of Theme.barThickness, position & floating mode
            margins {
                top: Theme.barPosition === "top" ? (Theme.marginTop + Theme.barThickness) : 0
                bottom: Theme.barPosition === "bottom" ? (Theme.marginTop + Theme.barThickness) : 0
                left: Theme.barPosition === "left" ? (Theme.marginTop + Theme.barThickness) : 0
                right: Theme.barPosition === "right" ? (Theme.marginTop + Theme.barThickness) : 0
            }

            property bool edgeSwitching: false

            Timer {
                id: edgeResetTimer
                interval: 16
                repeat: false
                onTriggered: notchWin.edgeSwitching = false
            }

            Connections {
                target: Theme
                function onBarPositionChanged() {
                    if (notifDrop.shown) {
                        notchWin.edgeSwitching = true;
                        edgeResetTimer.restart();
                    }
                }
            }

            implicitWidth: Theme.isVertical ? notifDrop.maxWindowWidthV : notifDrop.maxWindowWidthH
            implicitHeight: Theme.isVertical ? notifDrop.maxWindowHeightV : notifDrop.maxWindowHeightH
            color: "transparent"
            visible: notifDrop.shown && !notchWin.edgeSwitching

            NotifNotch {
                id: notifDrop
                edge: Theme.barPosition
                x: Theme.barPosition === "left"
                    ? 0
                    : (Theme.barPosition === "right" ? (parent.width - width) : ((parent.width - width) / 2))
                y: Theme.barPosition === "top"
                    ? 0
                    : (Theme.barPosition === "bottom" ? (parent.height - height) : ((parent.height - height) / 2))
                controller: notifCenter
            }
        }
    }
}
