pragma Singleton
import QtQuick
import Quickshell

/**
 * What differs between the two sessions this shell runs in: niri on Wayland
 * and i3 on X11. Ask Qt which platform it picked rather than reading the
 * environment, which can be stale (a tmux server started under the other
 * session).
 *
 * Everything that talks to the compositor or the clipboard goes through here,
 * so surfaces never name niri, i3, wl-copy or xclip themselves.
 */
Singleton {
    id: root

    readonly property bool x11: Qt.platform.pluginName === "xcb"
    readonly property string scripts: Quickshell.env("HOME") + "/dotfiles/scripts/"

    /** Puts `text` on the clipboard. */
    function copy(text) {
        if (x11)
            Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | xclip -selection clipboard", "_", text]);
        else
            Quickshell.execDetached(["wl-copy", "--", text]);
    }

    /**
     * Focuses the first window whose app id / class / instance / title
     * contains `token` (case-insensitive). With `orRun`, runs that argv when
     * no window matches.
     */
    function focusApp(token, orRun) {
        Quickshell.execDetached([scripts + "qs-focus-app", token].concat(orRun ? orRun : []));
    }

    /** Ends the session (the Power surface's Logout). */
    readonly property var logoutArgv: x11
        ? ["i3-msg", "exit"]
        : ["niri", "msg", "action", "quit", "--skip-confirmation"]

    /** Shell command that sets wallpaper "$1" (the state file is written separately). */
    readonly property string wallpaperCmd: x11
        ? "feh --no-fehbg --no-xinerama --bg-fill \"$1\""
        : "awww img \"$1\" --transition-type fade --transition-fps 60"

    /** Region screenshot: saved to ~/Pictures/screenshots and copied. */
    readonly property string screenshotScript: scripts + (x11 ? "screenshot-x11.sh" : "screenshot.sh")
}
