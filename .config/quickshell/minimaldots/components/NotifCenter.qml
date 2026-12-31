import QtQuick
import Quickshell
import Quickshell.Services.Notifications

QtObject {
    id: root

    // ==================== CORE STATE ====================
    property bool active: false
    property bool expanded: false
    property int notifSequence: 0
    property var currentNotif: null
    property var _queue: []
    readonly property int queuedCount: _queue.length
    readonly property int _maxQueueSize: 12

    // ==================== SNAPSHOT PROPERTIES ====================
    property int notifId: 0
    property string appName: ""
    property string desktopEntry: ""
    property string appIcon: ""
    property string resolvedAppIcon: ""
    property string image: ""
    property string resolvedImage: ""
    property string summary: ""
    property string body: ""
    property string bodyPreview: ""
    property string formattedBody: ""
    property int urgency: NotificationUrgency.Normal
    readonly property bool isLow: urgency === NotificationUrgency.Low
    readonly property bool isNormal: urgency === NotificationUrgency.Normal
    readonly property bool isCritical: urgency === NotificationUrgency.Critical

    property real expireTimeout: -1
    property int effectiveTimeoutMs: 0
    property int totalTimeoutMs: 0
    property int remainingTimeoutMs: 0
    readonly property real timeoutProgress: totalTimeoutMs > 0
        ? Math.max(0, Math.min(1, remainingTimeoutMs / totalTimeoutMs))
        : 0

    property bool isTransient: false
    property bool resident: false
    property bool hasActionIcons: false
    property var actions: []
    property bool hasInlineReply: false
    property string inlineReplyPlaceholder: ""
    property bool lastGeneration: false
    property var hints: ({})
    property string category: ""
    property bool hasProgress: false
    property real progressValue: 0
    property string syncTag: ""
    property string receivedTime: ""
    property bool replySentFeedback: false

    // ==================== PAUSE / INTERACTION STATE ====================
    property int _hoverCount: 0
    property int _replyFocusCount: 0
    property double _timerStartedAt: 0
    property int _segmentRemainingMs: 0
    property bool _wasPaused: false
    readonly property bool timerPaused: expanded || _hoverCount > 0 || _replyFocusCount > 0

    onActiveChanged: {
        if (!active) {
            _hoverCount = 0;
            _replyFocusCount = 0;
            _wasPaused = false;
            _segmentRemainingMs = 0;
            replySentFeedback = false;
            _replyFeedbackTimer.stop();
        }
    }

    onTimerPausedChanged: {
        if (!root.active || root.totalTimeoutMs <= 0) {
            _wasPaused = root.timerPaused;
            return;
        }
        if (root.timerPaused && !_wasPaused) {
            const elapsed = Math.max(0, Date.now() - root._timerStartedAt);
            const left = Math.max(1200, root._segmentRemainingMs - elapsed);
            root.remainingTimeoutMs = left;
            root._segmentRemainingMs = left;
            root._hideTimer.stop();
        } else if (!root.timerPaused && _wasPaused) {
            if (root._segmentRemainingMs > 0) {
                root._timerStartedAt = Date.now();
                root._hideTimer.interval = Math.max(100, Math.round(root._segmentRemainingMs));
                root._hideTimer.restart();
            }
        }
        _wasPaused = root.timerPaused;
    }

    // ==================== HELPERS ====================
    function _isSafeUrl(url) {
        if (typeof url !== "string") return false;
        return /^(https?:\/\/|mailto:)/i.test(url.trim());
    }

    function _escapeHtml(str) {
        return String(str)
            .replace(/&(?!amp;|lt;|gt;|quot;|apos;|#\d+;|#x[0-9a-fA-F]+;)/g, "&amp;")
            .replace(/</g, "&lt;")
            .replace(/>/g, "&gt;");
    }

    function _escapeAttr(str) {
        return String(str)
            .replace(/&(?!amp;|lt;|gt;|quot;|apos;|#\d+;|#x[0-9a-fA-F]+;)/g, "&amp;")
            .replace(/</g, "&lt;")
            .replace(/>/g, "&gt;")
            .replace(/"/g, "&quot;");
    }

    function _decodeEntities(str) {
        return String(str)
            .replace(/&nbsp;/gi, " ")
            .replace(/&quot;/gi, "\"")
            .replace(/&apos;/gi, "'")
            .replace(/&#x([0-9a-fA-F]+);/gi, (_, hex) => {
                const code = parseInt(hex, 16);
                return isNaN(code) ? "" : String.fromCodePoint(code);
            })
            .replace(/&#(\d+);/g, (_, dec) => {
                const code = parseInt(dec, 10);
                return isNaN(code) ? "" : String.fromCodePoint(code);
            })
            .replace(/&lt;/gi, "<")
            .replace(/&gt;/gi, ">")
            .replace(/&amp;/gi, "&");
    }

    function _parseAttr(attrs, name) {
        const re = new RegExp("(?:^|\\s)" + name + "\\s*=\\s*(?:\"([^\"]*)\"|'([^']*)'|([^\\s\"'=<>`]+))", "i");
        const m = re.exec(attrs || "");
        if (!m) return "";
        const raw = m[1] !== undefined ? m[1] : (m[2] !== undefined ? m[2] : (m[3] !== undefined ? m[3] : ""));
        return _decodeEntities(raw).trim();
    }

    function _normalizeSafeImageSrc(src) {
        if (typeof src !== "string") return "";
        const s = src.trim();
        if (!s) return "";
        if (s.startsWith("file://") || s.startsWith("image://")) return s;
        if (s.startsWith("/")) return "file://" + s;
        return "";
    }

    function _formatBody(raw) {
        if (!raw) return "";
        const normalized = String(raw).replace(/\r\n/g, "\n").replace(/\r/g, "\n");
        const tagRe = /<(\/?)(b|i|u|br|a|img)(\s[^>]*)?\s*(\/?)>/gi;
        let out = "";
        let lastIndex = 0;
        const openStack = [];
        const skippedAnchorStack = [];
        let match;

        const appendText = chunk => {
            if (!chunk) return;
            out += _escapeHtml(chunk).replace(/\n/g, "<br/>");
        };

        while ((match = tagRe.exec(normalized)) !== null) {
            appendText(normalized.slice(lastIndex, match.index));
            lastIndex = tagRe.lastIndex;

            const isClose = match[1] === "/";
            const tag = match[2].toLowerCase();
            const attrs = match[3] || "";

            if (tag === "br") {
                out += "<br/>";
                continue;
            }

            if (tag === "img") {
                if (isClose) continue;
                const src = _normalizeSafeImageSrc(_parseAttr(attrs, "src"));
                const alt = _parseAttr(attrs, "alt");
                if (src !== "") {
                    out += "<img src=\"" + _escapeAttr(src) + "\" width=\"180\"/>";
                } else if (alt !== "") {
                    out += "[" + _escapeHtml(alt) + "]";
                }
                continue;
            }

            if (tag === "a") {
                if (!isClose) {
                    const href = _parseAttr(attrs, "href");
                    if (_isSafeUrl(href)) {
                        out += "<a href=\"" + _escapeAttr(href) + "\">";
                        openStack.push("a");
                        skippedAnchorStack.push(false);
                    } else {
                        skippedAnchorStack.push(true);
                    }
                } else {
                    const wasSkipped = skippedAnchorStack.pop();
                    if (!wasSkipped) {
                        const idx = openStack.lastIndexOf("a");
                        if (idx !== -1) {
                            while (openStack.length > idx) {
                                out += "</" + openStack.pop() + ">";
                            }
                        }
                    }
                }
                continue;
            }

            // Simple formatting tags: b, i, u
            if (!isClose) {
                out += "<" + tag + ">";
                openStack.push(tag);
            } else {
                const idx = openStack.lastIndexOf(tag);
                if (idx !== -1) {
                    while (openStack.length > idx) {
                        out += "</" + openStack.pop() + ">";
                    }
                }
            }
        }

        appendText(normalized.slice(lastIndex));
        while (openStack.length > 0) {
            out += "</" + openStack.pop() + ">";
        }
        return out;
    }

    function _stripMarkup(raw) {
        if (!raw) return "";
        const withSpaces = String(raw)
            .replace(/<br\s*\/?>/gi, " ")
            .replace(/<\/?(?:b|i|u|a|img|br|p|div|span)(?:\s[^>]*)?>/gi, "");
        return _decodeEntities(withSpaces).replace(/\s+/g, " ").trim();
    }

    function _stripMarkupKeepLines(raw) {
        if (!raw) return "";
        const normalized = String(raw)
            .replace(/\r\n/g, "\n")
            .replace(/\r/g, "\n")
            .replace(/<br\s*\/?>/gi, "\n")
            .replace(/<\/?(?:b|i|u|a|img|br|p|div|span)(?:\s[^>]*)?>/gi, "");
        return _decodeEntities(normalized).trim();
    }

    function _resolveIconSource(raw) {
        if (typeof raw !== "string") return "";
        const s = raw.trim();
        if (!s) return "";
        if (s.startsWith("image://") || s.startsWith("file://")) return s;
        if (s.startsWith("/")) return "file://" + s;
        try {
            return Quickshell.iconPath(s, true) || "";
        } catch (e) {
            return "";
        }
    }

    function _lookupDesktopEntry(entryId) {
        if (!entryId) return null;
        try {
            if (DesktopEntries && typeof DesktopEntries.byId === "function") {
                const found = DesktopEntries.byId(entryId);
                if (found) return found;
            }
            if (DesktopEntries && typeof DesktopEntries.heuristicLookup === "function") {
                const guessed = DesktopEntries.heuristicLookup(entryId);
                if (guessed) return guessed;
            }
        } catch (e) {}
        return null;
    }

    function _computeTimeoutMs(notification) {
        if (!notification) return 5000;
        const raw = notification.expireTimeout;
        if (raw === 0) return 0;
        if (typeof raw === "number" && !isNaN(raw) && raw > 0) {
            return Math.max(500, Math.round(raw));
        }
        if (notification.urgency === NotificationUrgency.Critical) return 0;
        if (notification.urgency === NotificationUrgency.Low) return 3500;
        return 5000;
    }

    function _getSyncTag(notification) {
        if (!notification || !notification.hints) return "";
        const h = notification.hints;
        const tag = h["x-canonical-private-synchronous"] || h["synchronous"] || "";
        return (typeof tag === "string") ? tag.trim() : "";
    }

    function _formatNowTime() {
        const d = new Date();
        const hh = String(d.getHours()).padStart(2, "0");
        const mm = String(d.getMinutes()).padStart(2, "0");
        return hh + ":" + mm;
    }

    function _extractActions(notification) {
        const result = [];
        if (!notification || !notification.actions) return result;
        for (let i = 0; i < notification.actions.length; i++) {
            const act = notification.actions[i];
            if (!act) continue;
            if (act.identifier === "inline-reply") continue;
            result.push(act);
        }
        return result;
    }

    function resolveActionIcon(action) {
        if (!root.hasActionIcons || !action || !action.identifier) return "";
        return root._resolveIconSource(action.identifier);
    }

    function _recordHistory(notification) {
        if (!notification) return;
        if (notification.transient === true) return;
        if (notification.lastGeneration === true) return;
        const app = notification.appName || notification.desktopEntry || "";
        if (app === "MinimalDots Notifications") return;
        const sum = notification.summary || app || "Notification";
        const preview = root._stripMarkup(notification.body || "");
        Quickshell.execDetached([
            "bash",
            Quickshell.env("HOME") + "/.config/minimaldots/scripts/notifications.sh",
            "--record",
            app,
            sum,
            preview,
            String(notification.urgency)
        ]);
    }

    function _quietClose(notif) {
        if (!notif) return;
        try {
            notif.expire();
        } catch (e) {}
    }

    function _resetTimeoutForCurrent(notification) {
        const ms = root._computeTimeoutMs(notification);
        root.effectiveTimeoutMs = ms;
        root.totalTimeoutMs = ms;
        root.remainingTimeoutMs = ms;
        root._segmentRemainingMs = ms;
        root._hideTimer.stop();
        if (ms > 0 && !root.timerPaused && root.active) {
            root._timerStartedAt = Date.now();
            root._hideTimer.interval = ms;
            root._hideTimer.restart();
        }
        root._wasPaused = root.timerPaused;
    }

    function _syncFromCurrent(isUpdate) {
        const n = root.currentNotif;
        if (!n) return;

        const entry = root._lookupDesktopEntry(n.desktopEntry || "");
        const entryName = (entry && entry.name) ? entry.name : "";
        const entryIcon = (entry && entry.icon) ? entry.icon : "";

        root.notifId = (typeof n.id === "number") ? n.id : 0;
        root.desktopEntry = n.desktopEntry || "";
        root.appName = n.appName || entryName || n.desktopEntry || "";
        root.appIcon = n.appIcon || "";
        root.image = n.image || "";
        root.resolvedImage = root._resolveIconSource(root.image);

        let appIconSrc = root._resolveIconSource(root.appIcon);
        if (appIconSrc === "" && entryIcon !== "") {
            appIconSrc = root._resolveIconSource(entryIcon);
        }
        if (appIconSrc === "" && root.appName !== "") {
            appIconSrc = root._resolveIconSource(root.appName.toLowerCase());
        }
        root.resolvedAppIcon = appIconSrc;

        root.summary = n.summary || root.appName || "Notification";
        const rawBody = n.body || "";
        root.body = root._stripMarkupKeepLines(rawBody);
        root.bodyPreview = root._stripMarkup(rawBody);
        root.formattedBody = root._formatBody(rawBody);
        root.urgency = n.urgency;
        root.expireTimeout = (typeof n.expireTimeout === "number") ? n.expireTimeout : -1;
        root.isTransient = n.transient === true;
        root.resident = n.resident === true;
        root.hasActionIcons = n.hasActionIcons === true;
        root.actions = root._extractActions(n);
        root.hasInlineReply = n.hasInlineReply === true;
        root.inlineReplyPlaceholder = n.inlineReplyPlaceholder || "";
        root.lastGeneration = n.lastGeneration === true;

        const h = n.hints || ({});
        root.hints = h;
        root.category = (typeof h.category === "string") ? h.category.trim() : "";
        root.syncTag = root._getSyncTag(n);

        if (typeof h.value === "number" && !isNaN(h.value)) {
            root.hasProgress = true;
            root.progressValue = Math.max(0, Math.min(100, h.value));
        } else {
            root.hasProgress = false;
            root.progressValue = 0;
        }

        if (!isUpdate) {
            root.receivedTime = root._formatNowTime();
        }

        root._resetTimeoutForCurrent(n);
    }

    function _removeFromQueue(notification) {
        if (!notification || root._queue.length === 0) return;
        const filtered = root._queue.filter(item => item !== notification);
        if (filtered.length !== root._queue.length) {
            root._queue = filtered;
        }
    }

    function _pruneQueueBySyncTag(tag) {
        if (!tag || root._queue.length === 0) return;
        const kept = [];
        for (let i = 0; i < root._queue.length; i++) {
            const item = root._queue[i];
            if (root._getSyncTag(item) === tag) {
                root._quietClose(item);
            } else {
                kept.push(item);
            }
        }
        if (kept.length !== root._queue.length) {
            root._queue = kept;
        }
    }

    function _enqueue(notification, toFront) {
        const next = root._queue.slice();
        if (toFront) {
            next.unshift(notification);
        } else {
            next.push(notification);
        }
        while (next.length > root._maxQueueSize) {
            const dropped = next.shift();
            if (dropped && dropped !== notification) {
                root._quietClose(dropped);
            }
        }
        root._queue = next;
    }

    function _showNotification(notification, preserveExpanded) {
        root.currentNotif = notification;
        if (!preserveExpanded) {
            root.expanded = false;
        }
        root.replySentFeedback = false;
        root._replyFeedbackTimer.stop();
        root.notifSequence += 1;
        root.active = true;
        root._syncFromCurrent(false);
    }

    function _advanceOrHide() {
        root._hideTimer.stop();
        if (root._queue.length > 0) {
            const nextList = root._queue.slice();
            const nextNotif = nextList.shift();
            root._queue = nextList;
            root._showNotification(nextNotif, false);
        } else {
            root.expanded = false;
            root.active = false;
            root.totalTimeoutMs = 0;
            root.remainingTimeoutMs = 0;
            root._segmentRemainingMs = 0;
        }
    }

    function _expireCurrent() {
        if (root.timerPaused) return;
        const n = root.currentNotif;
        root._hideTimer.stop();
        root.currentNotif = null;
        if (n) {
            try {
                n.expire();
            } catch (e) {}
        }
        root._advanceOrHide();
    }

    // ==================== PUBLIC API ====================
    function toggleExpanded() {
        if (!root.active) return;
        root.expanded = !root.expanded;
    }

    function expand() {
        if (!root.active) return;
        root.expanded = true;
    }

    function collapse() {
        root.expanded = false;
    }

    function dismiss() {
        root._hideTimer.stop();
        const n = root.currentNotif;
        root.currentNotif = null;
        if (n) {
            try {
                n.dismiss();
            } catch (e) {}
        }
        root._advanceOrHide();
    }

    function dismissAll() {
        root._hideTimer.stop();
        const cur = root.currentNotif;
        const pending = root._queue.slice();
        root.currentNotif = null;
        root._queue = [];
        root.expanded = false;
        root.active = false;
        root.totalTimeoutMs = 0;
        root.remainingTimeoutMs = 0;
        root._segmentRemainingMs = 0;
        if (cur) {
            try {
                cur.dismiss();
            } catch (e) {}
        }
        for (let i = 0; i < pending.length; i++) {
            try {
                pending[i].dismiss();
            } catch (e) {}
        }
    }

    function nextQueued() {
        if (root._queue.length === 0) return;
        const prev = root.currentNotif;
        root.currentNotif = null;
        const nextList = root._queue.slice();
        const nextNotif = nextList.shift();
        if (prev && !prev.transient && root._getSyncTag(prev) === "") {
            nextList.push(prev);
        } else if (prev) {
            root._quietClose(prev);
        }
        root._queue = nextList;
        root._showNotification(nextNotif, root.expanded);
    }

    function invokeAction(action) {
        if (!action) return;
        try {
            action.invoke();
        } catch (e) {}
        // Non-resident notifications emit closed(), which triggers _advanceOrHide().
        // Resident notifications stay visible.
    }

    function sendInlineReply(text) {
        const trimmed = (typeof text === "string") ? text.trim() : "";
        const n = root.currentNotif;
        if (!trimmed || !n || !n.hasInlineReply) return false;
        try {
            n.sendInlineReply(trimmed);
            if (n.resident) {
                root.replySentFeedback = true;
                root._replyFeedbackTimer.restart();
            }
            return true;
        } catch (e) {
            return false;
        }
    }

    function openLink(url) {
        if (!root._isSafeUrl(url)) return;
        Quickshell.execDetached(["xdg-open", url.trim()]);
    }

    function adjustHover(delta) {
        if (!root.active && delta > 0) return;
        root._hoverCount = Math.max(0, root._hoverCount + delta);
    }

    function adjustReplyFocus(delta) {
        if (!root.active && delta > 0) return;
        root._replyFocusCount = Math.max(0, root._replyFocusCount + delta);
    }

    // ==================== TIMERS & CONNECTIONS ====================
    property Timer _hideTimer: Timer {
        interval: 5000
        repeat: false
        onTriggered: root._expireCurrent()
    }

    property Timer _tickTimer: Timer {
        interval: 100
        repeat: true
        running: root.active && root.totalTimeoutMs > 0 && !root.timerPaused
        onTriggered: {
            const elapsed = Math.max(0, Date.now() - root._timerStartedAt);
            root.remainingTimeoutMs = Math.max(0, root._segmentRemainingMs - elapsed);
        }
    }

    property Timer _replyFeedbackTimer: Timer {
        interval: 1500
        repeat: false
        onTriggered: root.replySentFeedback = false
    }

    property Connections _notifConnections: Connections {
        target: root.currentNotif
        ignoreUnknownSignals: true

        function onSummaryChanged() { root._syncFromCurrent(true); }
        function onBodyChanged() { root._syncFromCurrent(true); }
        function onAppNameChanged() { root._syncFromCurrent(true); }
        function onAppIconChanged() { root._syncFromCurrent(true); }
        function onImageChanged() { root._syncFromCurrent(true); }
        function onUrgencyChanged() { root._syncFromCurrent(true); }
        function onActionsChanged() { root._syncFromCurrent(true); }
        function onHasActionIconsChanged() { root._syncFromCurrent(true); }
        function onHasInlineReplyChanged() { root._syncFromCurrent(true); }
        function onInlineReplyPlaceholderChanged() { root._syncFromCurrent(true); }
        function onResidentChanged() { root._syncFromCurrent(true); }
        function onTransientChanged() { root._syncFromCurrent(true); }
        function onExpireTimeoutChanged() { root._syncFromCurrent(true); }
        function onHintsChanged() { root._syncFromCurrent(true); }
        function onDesktopEntryChanged() { root._syncFromCurrent(true); }
    }

    // ==================== NOTIFICATION SERVER ====================
    property NotificationServer _server: NotificationServer {
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        actionsSupported: true
        actionIconsSupported: true
        imageSupported: true
        inlineReplySupported: true

        onNotification: notification => {
            notification.tracked = true;

            notification.closed.connect(_reason => {
                root._removeFromQueue(notification);
                if (root.currentNotif === notification) {
                    root._hideTimer.stop();
                    root.currentNotif = null;
                    root._advanceOrHide();
                }
            });

            root._recordHistory(notification);

            const incomingSync = root._getSyncTag(notification);
            if (incomingSync !== "") {
                root._pruneQueueBySyncTag(incomingSync);
                if (root.currentNotif && root._getSyncTag(root.currentNotif) === incomingSync) {
                    const old = root.currentNotif;
                    root.currentNotif = null;
                    root._quietClose(old);
                    root._showNotification(notification, root.expanded);
                    return;
                }
            }

            if (root.active && root.currentNotif) {
                if (root.expanded) {
                    root._enqueue(notification, false);
                } else {
                    const prev = root.currentNotif;
                    root.currentNotif = null;
                    if (!prev.transient && root._getSyncTag(prev) === "") {
                        root._enqueue(prev, true);
                    } else {
                        root._quietClose(prev);
                    }
                    root._showNotification(notification, false);
                }
            } else {
                root._showNotification(notification, false);
            }
        }
    }
}
