//@ pragma UseQApplication

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.I3
import Quickshell.Wayland
import "services"

/**
 * Entry point. Per monitor, two windows:
 *   - `reserve`  an empty strip as tall as the rest pill that claims that much
 *                space, so tiled windows always sit below it.
 *   - `overlay`  a full-screen transparent window hosting Overlay (the
 *                morphing pill and its two dots) anchored at top-centre.
 *
 * The overlay window differs per session (Session.x11):
 *   niri  a layer-shell window on the Overlay layer.
 *   i3    an override-redirect popup anchored to the reserve strip, which
 *         is an X11 dock. A PanelWindow can't be used: i3 puts docks in its
 *         bar area and would shrink every tiled window to fit a full-screen
 *         one. i3 never focuses an unmanaged window, so while a surface is
 *         open scripts/qs-x11-focus takes X input focus, rofi-style. Needs a
 *         compositor (picom) for the transparency.
 *
 * Surfaces open via `qs ipc call pill <name>`: launcher, web, clipboard,
 * wallpaper, power, themes, notifications, agents (`claude` is
 * the same), tasks. `hide` closes whatever is open.
 *
 * On i3 the overlay is unmanaged, so it would sit above fullscreen windows.
 * It hides while the workspace shown on its monitor has a fullscreen window
 * (a surface opened by key still shows), and `toggleBar` hides it by hand.
 */
ShellRoot {
    id: root

    property string openMon: ""
    property string openSurface: ""

    IpcHandler {
        target: "pill"
        function launcher(): void      { root.toggle("launcher"); }
        function web(): void           { root.toggle("web"); }
        function clipboard(): void     { root.toggle("clipboard"); }
        function wallpaper(): void     { root.toggle("wallpaper"); }
        function power(): void         { root.toggle("power"); }
        function themes(): void        { root.toggle("themes"); }
        function notifications(): void { root.toggle("notifications"); }
        function agents(): void        { root.toggle("agents"); }
        function claude(): void        { root.toggle("agents"); }
        function tasks(): void         { root.toggle("tasks"); }
        function hide(): void          { root.close(); }
        function toggleBar(): void     { root.barHidden = !root.barHidden; }
    }

    /** Hidden by hand (`toggleBar`). */
    property bool barHidden: false
    /** i3 output name -> whether its visible workspace has a fullscreen window. */
    property var fullscreenOutputs: ({})

    function overlayHidden(screen) {
        return root.barHidden || root.fullscreenOutputs[screen.name] === true;
    }

    // ─── i3 fullscreen tracking ─────────────────────────────────────────────

    /** Any window/workspace change: re-read the tree (coalesced). */
    I3IpcListener {
        subscriptions: Session.x11 ? ["window", "workspace"] : []
        onIpcEvent: treeDelay.restart()
    }

    Timer {
        id: treeDelay
        interval: 50
        onTriggered: if (!treeProc.running) treeProc.running = true
    }

    Component.onCompleted: {
        Themes.refresh();
        if (Session.x11)
            treeDelay.start();
    }

    Process {
        id: treeProc
        command: ["i3-msg", "-t", "get_tree"]
        stdout: StdioCollector {
            onStreamFinished: root.readTree(text)
        }
    }

    function readTree(json) {
        var tree;
        try { tree = JSON.parse(json); } catch (e) { return; }

        function hasFullscreen(node, mode) {
            // i3 marks every workspace fullscreen_mode 1; only containers count.
            if (node.type !== "workspace" && node.fullscreen_mode === mode)
                return true;
            var kids = (node.nodes || []).concat(node.floating_nodes || []);
            for (var i = 0; i < kids.length; i++)
                if (hasFullscreen(kids[i], mode))
                    return true;
            return false;
        }

        // fullscreen_mode 2 = "fullscreen global": covers every output.
        var global = hasFullscreen(tree, 2);
        var result = {};
        (tree.nodes || []).forEach(function (output) {
            if (output.name.indexOf("__") === 0)
                return;
            var content = (output.nodes || []).find(function (n) { return n.type === "con"; });
            var visible = null;
            if (content && content.focus && content.focus.length > 0)
                visible = (content.nodes || []).find(function (w) { return w.id === content.focus[0]; });
            result[output.name] = global || (visible !== null && visible !== undefined && hasFullscreen(visible, 1));
        });
        root.fullscreenOutputs = result;
    }

    function toggle(surface) {
        var mon = Quickshell.screens[0].name;
        if (root.openMon === mon && root.openSurface === surface) {
            root.close();
            return;
        }
        root.openMon = mon;
        root.openSurface = surface;
    }

    function close() {
        root.openMon = "";
        root.openSurface = "";
    }

    function scaleFor(screen) {
        return screen ? (screen.height / 1080) * Flags.uiScale : 1;
    }

    /** Claims the rest pill's height along the top edge. Draws nothing, takes no input. */
    component Reserve: PanelWindow {
        readonly property real zone: 38 * root.scaleFor(screen)

        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: zone
        aboveWindows: true
        anchors { top: true; left: true; right: true }
        implicitHeight: zone

        mask: Region {}
    }

    // ─── niri (Wayland) ─────────────────────────────────────────────────────

    Variants {
        model: Session.x11 ? [] : Quickshell.screens

        Reserve {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Session.x11 ? [] : Quickshell.screens

        PanelWindow {
            id: overlay
            required property var modelData
            readonly property string surface: root.openMon === modelData.name ? root.openSurface : ""
            readonly property bool surfaceOpen: surface.length > 0

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: surfaceOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
            WlrLayershell.namespace: "pill"
            anchors { top: true; left: true; right: true; bottom: true }

            // Only the pills take input, unless a surface is open: then the whole
            // screen does, so a click outside closes it.
            mask: surfaceOpen ? fullRegion : barRegion
            Region {
                id: barRegion
                regions: [pillRegion, notifRegion, agentRegion]
            }
            Region {
                id: notifRegion
                item: content.notifPill
            }
            Region {
                id: agentRegion
                item: content.agentPill
            }
            Region {
                id: pillRegion
                x: content.pillRect.x
                y: content.pillRect.y
                width: content.pillRect.width
                height: content.pillRect.height
            }
            Region {
                id: fullRegion
                width: overlay.width
                height: overlay.height
            }

            Overlay {
                id: content
                anchors.fill: parent
                s: root.scaleFor(overlay.modelData)
                surface: overlay.surface
                onCloseRequested: root.close()
                onToggleRequested: (name) => root.toggle(name)
            }

            onSurfaceOpenChanged: if (surfaceOpen) content.focusIn()
        }
    }

    // ─── i3 (X11) ───────────────────────────────────────────────────────────

    Variants {
        model: Session.x11 ? Quickshell.screens : []

        Scope {
            id: x11
            required property var modelData
            readonly property string surface: root.openMon === modelData.name ? root.openSurface : ""
            readonly property bool surfaceOpen: surface.length > 0

            Reserve {
                id: reserve
                screen: x11.modelData
            }

            PopupWindow {
                id: overlay
                anchor.window: reserve
                anchor.rect.x: 0
                anchor.rect.y: 0
                implicitWidth: x11.modelData.width
                implicitHeight: x11.modelData.height
                visible: x11.surfaceOpen || !root.overlayHidden(x11.modelData)
                color: "transparent"

                /**
                 * On X11 the mask is the window's shape: it clips drawing as
                 * well as input. At rest it pads the pills so the notch's ears
                 * and the drop shadows aren't cut off; kept small below, where
                 * the padding swallows clicks meant for the windows under it.
                 */
                mask: x11.surfaceOpen ? fullRegion : barRegion
                readonly property real sidePad: 14 * content.s
                readonly property real bottomPad: 10 * content.s
                readonly property real ear: 16 * content.s

                Region {
                    id: barRegion
                    regions: [pillRegion, notifRegion, agentRegion]
                }
                Region {
                    id: pillRegion
                    x: content.pillRect.x - overlay.ear - overlay.sidePad
                    y: content.pillRect.y
                    width: content.pillRect.width + 2 * (overlay.ear + overlay.sidePad)
                    height: content.pillRect.height + overlay.bottomPad
                }
                Region {
                    id: notifRegion
                    x: content.notifPill.x - overlay.sidePad
                    y: 0
                    width: content.notifPill.width + 2 * overlay.sidePad
                    height: content.notifPill.y + content.notifPill.height + overlay.bottomPad
                }
                Region {
                    id: agentRegion
                    x: content.agentPill.x - overlay.sidePad
                    y: 0
                    width: content.agentPill.width + 2 * overlay.sidePad
                    height: content.agentPill.y + content.agentPill.height + overlay.bottomPad
                }
                Region {
                    id: fullRegion
                    width: overlay.width
                    height: overlay.height
                }

                Overlay {
                    id: content
                    anchors.fill: parent
                    s: root.scaleFor(x11.modelData)
                    surface: x11.surface
                    onCloseRequested: root.close()
                    onToggleRequested: (name) => root.toggle(name)

                    /**
                     * Keyboard focus follows the surface. Focus is only ever
                     * ours while a surface is open: if we hold it with none
                     * open (a close raced a grab), hand it back. If i3 takes
                     * it away mid-surface (a new window, a workspace switch),
                     * close, as a click outside would.
                     */
                    property bool hadFocus: false
                    Window.onActiveChanged: {
                        if (Window.active) {
                            if (x11.surfaceOpen)
                                hadFocus = true;
                            else
                                x11.release();
                        } else if (hadFocus) {
                            hadFocus = false;
                            if (x11.surfaceOpen)
                                root.close();
                        }
                    }
                }
            }

            readonly property var focusCmd: [Session.scripts + "qs-x11-focus"]

            Process {
                id: grabProc
                command: x11.focusCmd.concat(["grab", String(Quickshell.processId),
                    String(x11.modelData.x), String(x11.modelData.y),
                    String(x11.modelData.width), String(x11.modelData.height)])
                // Closed while grabbing: give focus straight back.
                onExited: if (!x11.surfaceOpen) x11.release()
            }

            Process {
                id: releaseProc
                command: x11.focusCmd.concat(["release", String(Quickshell.processId)])
            }

            function release() {
                content.hadFocus = false;
                if (!grabProc.running)
                    releaseProc.running = true;
            }

            onSurfaceOpenChanged: {
                if (surfaceOpen) {
                    content.focusIn();
                    if (!grabProc.running)
                        grabProc.running = true;
                } else {
                    release();
                }
            }
        }
    }
}
