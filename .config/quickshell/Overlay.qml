import QtQuick
import "services"

/**
 * Everything drawn on a monitor's overlay window: the morphing pill hanging
 * from the top edge with the notification dot on its right and the agents dot
 * on its left, plus the click-outside catcher while a surface is open.
 *
 * Window-agnostic: shell.qml hosts it in a layer-shell window on niri and in
 * an override-redirect popup on i3, and builds each window's input mask from
 * `pill`, `notifPill`, `agentPill` and `pillRect`.
 */
Item {
    id: root

    property real s: 1
    property string surface: ""
    readonly property bool surfaceOpen: surface.length > 0

    readonly property alias pill: pill
    readonly property alias notifPill: notifPill
    readonly property alias agentPill: agentPill

    /**
     * Where the pill is or is growing to, so the mask covers a morph from its
     * first frame.
     */
    readonly property rect pillRect: {
        const w = Math.max(pill.width, pill.targetW);
        return Qt.rect(pill.x + (pill.width - w) / 2, pill.y, w, Math.max(pill.height, pill.targetH));
    }

    signal closeRequested()
    signal toggleRequested(string surface)

    /** Gives the open surface keyboard focus (the window must be active too). */
    function focusIn() { focusScope.forceActiveFocus(); }

    MouseArea {
        anchors.fill: parent
        enabled: root.surfaceOpen
        acceptedButtons: Qt.AllButtons
        onPressed: (mouse) => {
            const r = root.pillRect;
            const inside = mouse.x >= r.x && mouse.x <= r.x + r.width
                && mouse.y >= r.y && mouse.y <= r.y + r.height;
            if (!inside || mouse.y <= r.y + 40 * pill.s)
                root.closeRequested();
        }
    }

    // Surfaces take focus themselves; keys they don't handle (Escape)
    // bubble up here.
    FocusScope {
        id: focusScope
        anchors.fill: parent
        focus: root.surfaceOpen
        Keys.onEscapePressed: root.closeRequested()

        Pill {
            id: pill
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            s: root.s
            surface: root.surface
            onRequestClose: root.closeRequested()
        }

        /**
         * Floats beside the main pill's right edge, on top of it. With
         * the notification centre open it docks its bell in the
         * centre's header slot (Notifications.bellSlot), right of the
         * unread count; both ends follow the notch's live edge.
         */
        NotifPill {
            id: notifPill
            z: 1
            readonly property real restLeft: 26 * root.s
            readonly property real dockLeft: -(16 + 12) * root.s - dotW / 2
            anchors.top: parent.top
            anchors.topMargin: (4 + 4 * mergeT) * root.s
            anchors.left: pill.right
            anchors.leftMargin: restLeft + (dockLeft - restLeft) * mergeT
            s: root.s
            merged: root.surface === "notifications"
            onBellClicked: root.toggleRequested("notifications")
        }

        /**
         * The bell's mirror on the left: agent sessions (Claude,
         * Antigravity) and media.
         * With the agents centre open it docks its sparkle in the
         * centre's header slot (Agents.dotSlot), left of the title.
         */
        AgentPill {
            id: agentPill
            z: 1
            readonly property real restRight: 26 * root.s
            readonly property real dockRight: -(16 + 12) * root.s - dotW / 2
            anchors.top: parent.top
            anchors.topMargin: (4 + 4 * mergeT) * root.s
            anchors.right: pill.left
            anchors.rightMargin: restRight + (dockRight - restRight) * mergeT
            s: root.s
            merged: root.surface === "agents"
            onDotClicked: root.toggleRequested("agents")
        }
    }
}
