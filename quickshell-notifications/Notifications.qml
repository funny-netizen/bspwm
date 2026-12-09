pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// Dunst replacement. Quickshell owns org.freedesktop.Notifications, so
// notify-send keeps working while history, DND and the toast UI all live
// here instead of in a separate daemon.
//
// Colors come from Theme.qml (colors.ini), which both the WallpaperPicker
// and the ColorPicker rewrite — no hardcoded palette.
Singleton {
    id: root

    // newest first, capped at 20 to match the old dunst history_length
    property var history: []
    // toasts currently on screen (max 3 is enforced by the toast window)
    property var active: []
    property bool dndOn: false
    property bool historyVisible: false

    NotificationServer {
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: false
        bodyHyperlinksSupported: false
        bodyImagesSupported: false
        actionsSupported: true
        actionIconsSupported: false
        imageSupported: false
        inlineReplySupported: false
        onNotification: n => root.incoming(n)
    }

    function progressOf(hints) {
        if (!hints) return -1
        const v = hints["value"] // dunst's `int:value:N` hint arrives here
        if (v === undefined || v === null) return -1
        const num = parseFloat(v)
        return isNaN(num) ? -1 : Math.max(0, Math.min(100, num))
    }

    function timeoutOf(n) {
        // notify-send without -t reports -1; mirror the old dunstrc values
        if (n.expireTimeout > 0) return n.expireTimeout
        return n.urgency === NotificationUrgency.Critical ? 30000 : 10000
    }

    function incoming(n) {
        if (!n) return
        // changevolume sends x-canonical-private-synchronous:volume — the
        // standard "replace the previous popup" hint. Summaries like
        // "Volume 30%" change on every step, so they can't be used as key.
        const syncKey = n.hints ? n.hints["x-canonical-private-synchronous"] : null
        const dedupeKey = syncKey ? "sync:" + syncKey
                                  : "app:" + (n.appName || "") + "|" + (n.summary || "")
        const item = {
            nid: n.id,
            key: dedupeKey,
            app: n.appName || "",
            summary: n.summary || "",
            body: String(n.body || "").replace(/<[^>]*>/g, ""),
            urgency: n.urgency,
            ts: Date.now(),
            timeout: root.timeoutOf(n),
            progress: root.progressOf(n.hints),
            hold: false,
            n: n
        }
        // keep the notification alive until we explicitly expire/dismiss it
        n.tracked = true

        // Collapse repeats from the same app+summary (e.g. volume steps):
        // the newest replaces the old one instead of stacking toasts.
        function dropOlder(list) {
            return list.filter(function (it) {
                if (it.key === item.key) {
                    try { if (it.n && it.n !== n) it.n.dismiss() } catch (e) {}
                    return false
                }
                return true
            })
        }
        root.history = [item].concat(dropOlder(root.history)).slice(0, 20)
        if (!root.dndOn)
            root.active = [item].concat(dropOlder(root.active))
    }

    // one timer for every toast — avoids creating a Timer per notification
    Timer {
        interval: 500
        running: true
        repeat: true
        onTriggered: root.expireDue()
    }

    function expireDue() {
        const now = Date.now()
        let changed = false
        const keep = root.active.filter(function (it) {
            if (it.hold || now - it.ts < it.timeout) return true
            changed = true
            try { if (it.n) it.n.expire() } catch (e) {}
            return false
        })
        if (changed) root.active = keep
    }

    function setHold(nid, on) {
        for (const it of root.active) {
            if (it.nid === nid) { it.hold = on; return }
        }
    }

    function dismiss(nid) {
        const hit = root.history.find(function (it) { return it.nid === nid })
        if (hit) { try { if (hit.n) hit.n.dismiss() } catch (e) {} }
        root.history = root.history.filter(function (it) { return it.nid !== nid })
        root.active = root.active.filter(function (it) { return it.nid !== nid })
    }

    function clear() {
        const known = root.history.concat(root.active)
        const seen = []
        for (const it of known) {
            if (!it || it.nid === -1) continue
            if (seen.indexOf(it.nid) !== -1) continue
            seen.push(it.nid)
            try { if (it.n) it.n.dismiss() } catch (e) {}
        }
        root.history = []
        root.active = []
    }

    function toggleDnd() { root.dndOn = !root.dndOn }

    function pop() {
        if (root.dndOn) root.dndOn = false
        if (root.history.length === 0) {
            root.active = [{
                nid: -1, app: "Notifications", summary: "Notifications",
                body: "History is empty", urgency: 1, ts: Date.now(),
                timeout: 2000, progress: -1, hold: false, n: null
            }]
            return
        }
        const it = root.history[0]
        it.ts = Date.now()
        root.active = [it].concat(root.active.filter(function (x) {
            return x.nid !== it.nid
        }))
    }

    IpcHandler {
        target: "notifications"
        function toggle(): void { root.historyVisible = !root.historyVisible }
        function show(): void { root.historyVisible = true }
        function hide(): void { root.historyVisible = false }
        function clear(): void { root.clear() }
        function dismiss(nid: int): void { root.dismiss(nid) }
        function pop(): void { root.pop() }
        function count(): int { return root.history.length }
        function activeCount(): int { return root.active.length }
        function toggleDnd(): void { root.toggleDnd() }
    }
}
