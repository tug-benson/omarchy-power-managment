import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons

Panel {
    id: root
    moduleName: "io.github.tug-benson.power-managment"
    manageIpc: false

    property var hostWidget: null
    property var anchorItem: null
    readonly property var barIdentity: hostWidget || root

    readonly property var service: hostWidget && hostWidget.service ? hostWidget.service
        : (bar && bar.shell && typeof bar.shell.serviceFor === "function"
            ? (bar.shell.serviceFor("io.github.tug-benson.power-managment") || bar.shell.serviceFor("power-managment")) : null)

    // Draft values; applied only on explicit Apply.
    property int editSaver: 1800
    property int editDisplay: 0
    property int editLock: 2700
    property string editIdleAction: "ignore"
    property int editIdleSec: 1800
    property string editLid: "suspend"
    property string editLidExt: "suspend"
    property string editLidDocked: "ignore"

    // Accordion: one section at a time, none open by default.
    property string expandedSection: ""
    property string confirmAction: ""

    readonly property var timeOptions: [
        { value: "0", label: "Never" },
        { value: "60", label: "1m" },
        { value: "120", label: "2m" },
        { value: "300", label: "5m" },
        { value: "600", label: "10m" },
        { value: "900", label: "15m" },
        { value: "1800", label: "30m" },
        { value: "2700", label: "45m" },
        { value: "3600", label: "60m" },
        { value: "5400", label: "90m" },
        { value: "7200", label: "120m" }
    ]
    readonly property var lidOptions: ["ignore", "suspend", "hibernate", "poweroff", "lock"]
    readonly property var idleOptions: ["ignore", "suspend", "suspend-then-hibernate", "hibernate", "poweroff", "lock"]

    function syncFromService() {
        if (!service) return
        editSaver = service.screensaverSec
        editDisplay = service.displayOffSec
        editLock = service.lockSec
        editIdleAction = service.idleAction
        editIdleSec = service.idleActionSec
        editLid = service.handleLidSwitch
        editLidExt = service.handleLidSwitchExternalPower
        editLidDocked = service.handleLidSwitchDocked
    }

    function toggleSection(name) {
        expandedSection = expandedSection === name ? "" : name
    }

    function labelFor(seconds) {
        if (seconds === 0) return "Never"
        if (seconds < 60) return seconds + "s"
        return (seconds / 60) + "m"
    }

    function statusLine() {
        if (!service) return "--"
        var parts = []
        parts.push(service.hypridleActive ? "idle active" : "idle inactive")
        parts.push(service.powerProfile)
        parts.push(service.isLaptop ? "laptop" : "desktop")
        return parts.join(" · ")
    }

    function confirmMessage() {
        if (confirmAction === "logout") return "Log out of this session?"
        if (confirmAction === "reboot") return "Reboot the machine?"
        if (confirmAction === "shutdown") return "Shut down the machine?"
        return ""
    }

    function acceptConfirm() {
        var action = root.confirmAction
        root.confirmAction = ""
        if (!service || action === "") return
        if (action === "logout") service.logout()
        else if (action === "reboot") service.reboot()
        else if (action === "shutdown") service.shutdown()
    }

    function onDialogKey(dx, dy) {
        if (root.confirmAction === "") return false
        confirmDialog.selectedIndex = confirmDialog.selectedIndex === 0 ? 1 : 0
        return true
    }

    onOpenedChanged: if (opened) root.syncFromService()

    KeyboardPanel {
        id: panel
        anchorItem: root.anchorItem
        owner: root.barIdentity
        bar: root.bar
        open: root.opened
        focusTarget: panel.loadedContent
        contentWidth: panel.fittedContentWidth(Style.space(390))
        contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

        content: Component {
            PanelKeyCatcher {
                id: keyCatcher
                anchors.fill: parent
                implicitHeight: contentColumn.implicitHeight

                onCloseRequested: {
                    if (root.confirmAction !== "") root.confirmAction = ""
                    else root.close()
                }
                onTabRequested: function(direction) {
                    if (root.confirmAction !== "") confirmDialog.selectedIndex = confirmDialog.selectedIndex === 0 ? 1 : 0
                    else root.switchPanel(direction)
                }
                onMoveRequested: function(dx, dy) {
                    if (root.confirmAction !== "") confirmDialog.selectedIndex = confirmDialog.selectedIndex === 0 ? 1 : 0
                }
                onActivateRequested: if (root.confirmAction !== "") root.acceptConfirm()
                onReturnRequested: if (root.confirmAction !== "") root.acceptConfirm()

                Column {
                    id: contentColumn
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    spacing: Style.spacing.panelGap

                    // ── Header ──
                    RowLayout {
                        width: parent.width
                        spacing: Style.spacing.rowGap

                        Text {
                            id: heroIcon
                            textFormat: Text.PlainText
                            text: "󰐥"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: Style.font.display
                            color: root.bar ? root.bar.foreground : Commons.Color.accent
                            Layout.alignment: Qt.AlignVCenter
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Style.space(2)
                            Text {
                                textFormat: Text.PlainText
                                text: "Power Managment"
                                color: root.bar ? root.bar.foreground : Commons.Color.foreground
                                font.family: Style.font.family
                                font.pixelSize: Style.font.title
                                font.bold: true
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            Text {
                                textFormat: Text.PlainText
                                text: root.statusLine()
                                color: Qt.darker(root.bar ? root.bar.foreground : Commons.Color.foreground, 1.4)
                                font.family: Style.font.family
                                font.pixelSize: Style.font.caption
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        ColumnLayout {
                            spacing: Style.space(2)
                            Layout.alignment: Qt.AlignTop
                            Text {
                                textFormat: Text.PlainText
                                text: service ? ("󱎫  " + service.uptime) : "󱎫  --"
                                font.family: Style.font.family
                                font.pixelSize: Style.font.caption
                                color: Qt.darker(root.bar ? root.bar.foreground : Commons.Color.foreground, 1.4)
                                horizontalAlignment: Text.AlignRight
                                Layout.alignment: Qt.AlignRight
                                elide: Text.ElideRight
                            }
                            PanelActionButton {
                                iconText: ""
                                tooltipText: "Refresh"
                                fontFamily: "JetBrainsMono Nerd Font"
                                Layout.alignment: Qt.AlignRight
                                onClicked: {
                                    if (service) service.refresh()
                                    root.syncFromService()
                                }
                            }
                        }
                    }

                    // Status feedback (one line, elided)
                    Text {
                        visible: service && (service.lastError || service.lastInfo)
                        width: parent.width
                        textFormat: Text.PlainText
                        text: service ? (service.lastError || service.lastInfo) : ""
                        color: service && service.lastError
                            ? Commons.Color.urgent
                            : (root.bar ? root.bar.foreground : Commons.Color.foreground)
                        font.family: Style.font.family
                        font.pixelSize: Style.font.caption
                        wrapMode: Text.Wrap
                    }

                    PanelSeparator {
                        foreground: root.bar ? root.bar.foreground : Commons.Color.foreground
                    }

                    // ── Quick actions (5 equal bordered buttons) ──
                    RowLayout {
                        width: parent.width
                        spacing: Style.spacing.controlGap

                        Repeater {
                            model: [
                                { icon: "󰒲", label: "Saver", action: "saver", tip: "Start screensaver" },
                                { icon: "󰌾", label: "Lock", action: "lock", tip: "Lock screen" },
                                { icon: "󰍃", label: "Logout", action: "logout", tip: "Log out" },
                                { icon: "󰜉", label: "Reboot", action: "reboot", tip: "Reboot" },
                                { icon: "󰐥", label: "Off", action: "shutdown", tip: "Shut down" }
                            ]
                            delegate: Button {
                                required property var modelData
                                Layout.fillWidth: true
                                bordered: true
                                iconText: modelData.icon
                                text: modelData.label
                                tooltipText: modelData.tip
                                fontFamily: "JetBrainsMono Nerd Font"
                                fontSize: Style.font.caption
                                iconSize: Style.font.icon
                                enabled: service && !service.busy
                                onClicked: {
                                    if (!service) return
                                    if (modelData.action === "saver") service.triggerScreensaver()
                                    else if (modelData.action === "lock") service.lockScreen()
                                    else root.confirmAction = modelData.action
                                }
                            }
                        }
                    }

                    PanelSeparator {
                        foreground: root.bar ? root.bar.foreground : Commons.Color.foreground
                    }

                    // ── Timings ──
                    Column {
                        width: parent.width
                        spacing: Style.spacing.rowGap

                        RowLayout {
                            width: parent.width
                            spacing: Style.spacing.controlGap
                            PanelSectionHeader {
                                text: " TIMINGS"
                                foreground: root.bar ? root.bar.foreground : Commons.Color.foreground
                                fontFamily: Style.font.family
                                Layout.fillWidth: true
                            }
                            Text {
                                textFormat: Text.PlainText
                                text: root.expandedSection === "timings" ? "" : ""
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: Style.font.caption
                                color: Commons.Color.accent
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.toggleSection("timings")
                            }
                        }

                        Column {
                            width: parent.width
                            visible: root.expandedSection === "timings"
                            spacing: Style.spacing.rowGap

                            RowLayout {
                                width: parent.width
                                Text {
                                    textFormat: Text.PlainText
                                    text: "Screensaver"
                                    color: Qt.darker(root.bar ? root.bar.foreground : Commons.Color.foreground, 1.25)
                                    font.family: Style.font.family
                                    font.pixelSize: Style.font.bodySmall
                                    Layout.fillWidth: true
                                }
                                Dropdown {
                                    value: String(root.editSaver)
                                    options: root.timeOptions
                                    showLabel: false
                                    onChanged: function(v) { root.editSaver = parseInt(v, 10) }
                                    implicitWidth: Style.space(110)
                                }
                            }
                            RowLayout {
                                width: parent.width
                                Text {
                                    textFormat: Text.PlainText
                                    text: "Display off"
                                    color: Qt.darker(root.bar ? root.bar.foreground : Commons.Color.foreground, 1.25)
                                    font.family: Style.font.family
                                    font.pixelSize: Style.font.bodySmall
                                    Layout.fillWidth: true
                                }
                                Dropdown {
                                    value: String(root.editDisplay)
                                    options: root.timeOptions
                                    showLabel: false
                                    onChanged: function(v) { root.editDisplay = parseInt(v, 10) }
                                    implicitWidth: Style.space(110)
                                }
                            }
                            RowLayout {
                                width: parent.width
                                Text {
                                    textFormat: Text.PlainText
                                    text: "Auto-lock"
                                    color: Qt.darker(root.bar ? root.bar.foreground : Commons.Color.foreground, 1.25)
                                    font.family: Style.font.family
                                    font.pixelSize: Style.font.bodySmall
                                    Layout.fillWidth: true
                                }
                                Dropdown {
                                    value: String(root.editLock)
                                    options: root.timeOptions
                                    showLabel: false
                                    onChanged: function(v) { root.editLock = parseInt(v, 10) }
                                    implicitWidth: Style.space(110)
                                }
                            }
                            Text {
                                visible: root.editLock > 0 && root.editSaver > 0 && root.editLock < root.editSaver
                                width: parent.width
                                textFormat: Text.PlainText
                                text: "Lock fires before the screensaver."
                                color: Commons.Color.urgent
                                font.family: Style.font.family
                                font.pixelSize: Style.font.caption
                                wrapMode: Text.Wrap
                            }
                            RowLayout {
                                width: parent.width
                                spacing: Style.spacing.controlGap
                                Button {
                                    text: "Reset"
                                    fontSize: Style.font.caption
                                    Layout.fillWidth: true
                                    onClicked: {
                                        root.editSaver = 1800
                                        root.editDisplay = 0
                                        root.editLock = 2700
                                    }
                                }
                                Button {
                                    text: service && service.busy ? "Applying…" : "Apply timings"
                                    fontSize: Style.font.caption
                                    Layout.fillWidth: true
                                    enabled: service && !service.busy
                                    onClicked: if (service) service.setAllTimings(root.editSaver, root.editDisplay, root.editLock)
                                }
                            }
                        }
                    }

                    // ── Idle & Suspend ──
                    Column {
                        width: parent.width
                        spacing: Style.spacing.rowGap

                        RowLayout {
                            width: parent.width
                            spacing: Style.spacing.controlGap
                            PanelSectionHeader {
                                text: " IDLE & SUSPEND"
                                foreground: root.bar ? root.bar.foreground : Commons.Color.foreground
                                fontFamily: Style.font.family
                                Layout.fillWidth: true
                            }
                            Text {
                                textFormat: Text.PlainText
                                text: service ? (service.idleAction + " · " + root.labelFor(service.idleActionSec)) : ""
                                color: Qt.darker(root.bar ? root.bar.foreground : Commons.Color.foreground, 1.4)
                                font.family: Style.font.family
                                font.pixelSize: Style.font.caption
                            }
                            Text {
                                textFormat: Text.PlainText
                                text: root.expandedSection === "idle" ? "" : ""
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: Style.font.caption
                                color: Commons.Color.accent
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.toggleSection("idle")
                            }
                        }

                        Column {
                            width: parent.width
                            visible: root.expandedSection === "idle"
                            spacing: Style.spacing.rowGap

                            RowLayout {
                                width: parent.width
                                Text {
                                    textFormat: Text.PlainText
                                    text: "Action"
                                    color: Qt.darker(root.bar ? root.bar.foreground : Commons.Color.foreground, 1.25)
                                    font.family: Style.font.family
                                    font.pixelSize: Style.font.bodySmall
                                    Layout.fillWidth: true
                                }
                                Dropdown {
                                    value: root.editIdleAction
                                    options: root.idleOptions
                                    showLabel: false
                                    onChanged: function(v) { root.editIdleAction = v }
                                    implicitWidth: Style.space(180)
                                }
                            }
                            RowLayout {
                                width: parent.width
                                Text {
                                    textFormat: Text.PlainText
                                    text: "Delay"
                                    color: Qt.darker(root.bar ? root.bar.foreground : Commons.Color.foreground, 1.25)
                                    font.family: Style.font.family
                                    font.pixelSize: Style.font.bodySmall
                                    Layout.fillWidth: true
                                }
                                Dropdown {
                                    value: String(root.editIdleSec)
                                    options: root.timeOptions
                                    showLabel: false
                                    onChanged: function(v) { root.editIdleSec = parseInt(v, 10) }
                                    implicitWidth: Style.space(110)
                                }
                            }
                            Text {
                                width: parent.width
                                textFormat: Text.PlainText
                                text: "Applies a logind drop-in through Polkit when you press Apply."
                                color: Qt.darker(root.bar ? root.bar.foreground : Commons.Color.foreground, 1.4)
                                font.family: Style.font.family
                                font.pixelSize: Style.font.caption
                                wrapMode: Text.Wrap
                            }
                            Button {
                                text: service && service.busy ? "Applying…" : "Apply idle"
                                fontSize: Style.font.caption
                                width: parent.width
                                enabled: service && !service.busy
                                onClicked: if (service) service.setIdleAction(root.editIdleAction, root.editIdleSec)
                            }
                        }
                    }

                    // ── Lid (laptop only) ──
                    Column {
                        width: parent.width
                        visible: service && service.lidPresent
                        spacing: Style.spacing.rowGap

                        RowLayout {
                            width: parent.width
                            spacing: Style.spacing.controlGap
                            PanelSectionHeader {
                                text: " LID"
                                foreground: root.bar ? root.bar.foreground : Commons.Color.foreground
                                fontFamily: Style.font.family
                                Layout.fillWidth: true
                            }
                            Text {
                                textFormat: Text.PlainText
                                text: service && service.ignoreLid ? "󰌢 Ignore" : (service ? service.handleLidSwitch : "")
                                color: service && service.ignoreLid
                                    ? Commons.Color.accent
                                    : Qt.darker(root.bar ? root.bar.foreground : Commons.Color.foreground, 1.4)
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: Style.font.caption
                            }
                            Text {
                                textFormat: Text.PlainText
                                text: root.expandedSection === "lid" ? "" : ""
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: Style.font.caption
                                color: Commons.Color.accent
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.toggleSection("lid")
                            }
                        }

                        Column {
                            width: parent.width
                            visible: root.expandedSection === "lid"
                            spacing: Style.spacing.rowGap

                            Toggle {
                                label: "Ignore lid close"
                                description: service && service.ignoreLid
                                    ? "Lid close blocked — power-saver while closed"
                                    : "Lid close handled by logind"
                                checked: service ? service.ignoreLid : false
                                enabled: service && service.lidPresent && !service.busy
                                width: parent.width
                                onClicked: if (service) service.toggleIgnoreLid()
                            }
                            RowLayout {
                                width: parent.width
                                Text {
                                    textFormat: Text.PlainText
                                    text: "On battery"
                                    color: Qt.darker(root.bar ? root.bar.foreground : Commons.Color.foreground, 1.25)
                                    font.family: Style.font.family
                                    font.pixelSize: Style.font.bodySmall
                                    Layout.fillWidth: true
                                }
                                Dropdown {
                                    value: root.editLid
                                    options: root.lidOptions
                                    showLabel: false
                                    enabled: service ? !service.ignoreLid : true
                                    onChanged: function(v) { root.editLid = v }
                                    implicitWidth: Style.space(140)
                                }
                            }
                            RowLayout {
                                width: parent.width
                                Text {
                                    textFormat: Text.PlainText
                                    text: "On AC"
                                    color: Qt.darker(root.bar ? root.bar.foreground : Commons.Color.foreground, 1.25)
                                    font.family: Style.font.family
                                    font.pixelSize: Style.font.bodySmall
                                    Layout.fillWidth: true
                                }
                                Dropdown {
                                    value: root.editLidExt
                                    options: root.lidOptions
                                    showLabel: false
                                    enabled: service ? !service.ignoreLid : true
                                    onChanged: function(v) { root.editLidExt = v }
                                    implicitWidth: Style.space(140)
                                }
                            }
                            RowLayout {
                                width: parent.width
                                Text {
                                    textFormat: Text.PlainText
                                    text: "Docked"
                                    color: Qt.darker(root.bar ? root.bar.foreground : Commons.Color.foreground, 1.25)
                                    font.family: Style.font.family
                                    font.pixelSize: Style.font.bodySmall
                                    Layout.fillWidth: true
                                }
                                Dropdown {
                                    value: root.editLidDocked
                                    options: root.lidOptions
                                    showLabel: false
                                    enabled: service ? !service.ignoreLid : true
                                    onChanged: function(v) { root.editLidDocked = v }
                                    implicitWidth: Style.space(140)
                                }
                            }
                            Button {
                                text: service && service.busy ? "Applying…" : "Apply lid"
                                fontSize: Style.font.caption
                                width: parent.width
                                enabled: service && !service.busy && !service.ignoreLid
                                onClicked: if (service) service.setLidActions(root.editLid, root.editLidExt, root.editLidDocked)
                            }
                        }
                    }

                    Text {
                        visible: service && !service.lidPresent
                        width: parent.width
                        textFormat: Text.PlainText
                        text: "No lid detected — lid settings hidden."
                        color: Qt.darker(root.bar ? root.bar.foreground : Commons.Color.foreground, 1.4)
                        font.family: Style.font.family
                        font.pixelSize: Style.font.caption
                    }

                    // ── Confirm overlay: no layout reflow, no overlap ──
                    ConfirmDialog {
                        id: confirmDialog
                        anchors.fill: parent
                        opened: root.confirmAction !== ""
                        message: root.confirmMessage()
                        onCanceled: root.confirmAction = ""
                        onConfirmed: root.acceptConfirm()
                    }
                }
            }
        }
    }
}
