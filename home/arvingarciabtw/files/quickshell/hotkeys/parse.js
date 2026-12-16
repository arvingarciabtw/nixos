.pragma library

// Extracts the binds niri would show in its "Important Hotkeys" overlay from
// a niri config.kdl. Mirrors niri's collect_actions/format_bind/key_name logic
// so the custom overlay stays in sync with the actual config.

function unescapeString(s) {
    return s.replace(/\\(["\\nrt])/g, function(_, c) {
        if (c === "n") return "\n";
        if (c === "r") return "\r";
        if (c === "t") return "\t";
        return c;
    });
}

function stripComments(text) {
    let out = "";
    let i = 0;
    const n = text.length;
    while (i < n) {
        const c = text[i];
        if (c === '"') {
            const start = i;
            i++;
            while (i < n) {
                if (text[i] === "\\") i += 2;
                else if (text[i] === '"') { i++; break; }
                else i++;
            }
            out += text.slice(start, i);
        } else if (c === "r" && (text[i + 1] === '"' || text[i + 1] === "#")) {
            // KDL raw string r#"..."# (variable number of hashes)
            let j = i + 1;
            let hashes = 0;
            while (j < n && text[j] === "#") { hashes++; j++; }
            if (j < n && text[j] === '"') {
                const close = '"' + "#".repeat(hashes);
                const end = text.indexOf(close, j + 1);
                if (end !== -1) {
                    const stop = end + close.length;
                    out += text.slice(i, stop);
                    i = stop;
                    continue;
                }
            }
            out += c;
            i++;
        } else if (c === "/" && text[i + 1] === "/") {
            while (i < n && text[i] !== "\n") i++;
        } else if (c === "/" && text[i + 1] === "*") {
            const end = text.indexOf("*/", i + 2);
            if (end === -1) break;
            i = end + 2;
        } else {
            out += c;
            i++;
        }
    }
    return out;
}

function extractBindsBlock(text) {
    const clean = stripComments(text);
    const match = clean.match(/(?:^|\n)[ \t]*binds[ \t]*\{/);
    if (!match) return null;
    let i = match.index + match[0].length;
    const n = clean.length;
    let depth = 1;
    const start = i;
    while (i < n && depth > 0) {
        const c = clean[i];
        if (c === '"') {
            i++;
            while (i < n) {
                if (clean[i] === "\\") i += 2;
                else if (clean[i] === '"') { i++; break; }
                else i++;
            }
        } else if (c === "{") {
            depth++;
            i++;
        } else if (c === "}") {
            depth--;
            if (depth === 0) return clean.slice(start, i);
            i++;
        } else {
            i++;
        }
    }
    return clean.slice(start);
}

function parseHeader(header) {
    let i = 0;
    const n = header.length;
    while (i < n && /\s/.test(header[i])) i++;
    const start = i;
    while (i < n && !/\s/.test(header[i])) i++;
    const rawKey = header.slice(start, i);
    const rest = header.slice(i);
    let hasCustomTitle = false;
    let customTitle = null;
    const strMatch = rest.match(/hotkey-overlay-title\s*=\s*"((?:[^"\\]|\\.)*)"/);
    if (strMatch) {
        hasCustomTitle = true;
        customTitle = unescapeString(strMatch[1]);
    } else if (/hotkey-overlay-title\s*=\s*null\b/.test(rest)) {
        hasCustomTitle = true;
        customTitle = null;
    }
    return { rawKey: rawKey, hasCustomTitle: hasCustomTitle, customTitle: customTitle };
}

function parseAction(body) {
    const match = body.match(/^\s*([A-Za-z0-9_-]+)/);
    if (!match) return null;
    let rest = body.slice(match[0].length).trim();
    if (rest.endsWith(";")) rest = rest.slice(0, -1).trim();
    return {
        actionName: match[1],
        argsRaw: rest,
        identity: match[1] + " " + rest,
    };
}

function parseBinds(block) {
    const binds = [];
    let i = 0;
    const n = block.length;

    function skipString() {
        i++;
        while (i < n) {
            if (block[i] === "\\") i += 2;
            else if (block[i] === '"') { i++; break; }
            else i++;
        }
    }

    while (true) {
        while (i < n && /\s/.test(block[i])) i++;
        if (i >= n) break;
        if (block[i] === ";") { i++; continue; }

        const start = i;
        while (i < n) {
            if (block[i] === '"') { skipString(); continue; }
            if (block[i] === "{") break;
            i++;
        }
        if (i >= n) break;
        const header = block.slice(start, i).trim();
        i++; // consume '{'
        const bodyStart = i;
        let depth = 1;
        while (i < n && depth > 0) {
            const c = block[i];
            if (c === '"') { skipString(); continue; }
            if (c === "{") depth++;
            else if (c === "}") depth--;
            i++;
        }
        const body = block.slice(bodyStart, i - 1).trim();
        const headerInfo = parseHeader(header);
        const action = parseAction(body);
        if (!headerInfo.rawKey || !action) continue;
        binds.push({
            rawKey: headerInfo.rawKey,
            hasCustomTitle: headerInfo.hasCustomTitle,
            customTitle: headerInfo.customTitle,
            actionName: action.actionName,
            argsRaw: action.argsRaw,
            identity: action.identity,
        });
    }
    return binds;
}

function firstQuoted(s) {
    const match = s.match(/"((?:[^"\\]|\\.)*)"/);
    return match ? unescapeString(match[1]) : s.split(/\s+/)[0] || "";
}

function prettifyKey(raw) {
    const map = {
        slash: "/", Slash: "/",
        comma: ",", Comma: ",",
        period: ".", Period: ".",
        minus: "-", Minus: "-",
        equal: "=", Equal: "=",
        grave: "`", Grave: "`",
        bracketleft: "[", BracketLeft: "[",
        bracketright: "]", BracketRight: "]",
        next: "Page Down", Next: "Page Down", Page_Down: "Page Down",
        prior: "Page Up", Prior: "Page Up", Page_Up: "Page Up",
        print: "PrtSc", Print: "PrtSc",
        return: "Enter", Return: "Enter",
        space: "Space", Space: "Space",
    };
    if (Object.prototype.hasOwnProperty.call(map, raw)) return map[raw];
    if (raw.length === 1 && /[A-Za-z]/.test(raw)) return raw.toUpperCase();
    return raw;
}

function keyParts(rawKey) {
    const parts = rawKey.split("+");
    const keyRaw = parts.pop();
    return { modifiers: parts, keyRaw: keyRaw };
}

function isScrollTrigger(keyRaw) {
    return /^(WheelScroll|TouchpadScroll|Mouse)/.test(keyRaw);
}

function formatKey(rawKey) {
    const parts = keyParts(rawKey);
    let hasSuper = false, hasCtrl = false, hasShift = false, hasAlt = false;
    for (const mod of parts.modifiers) {
        if (mod === "Mod" || mod === "Super") hasSuper = true;
        else if (mod === "Ctrl" || mod === "Control") hasCtrl = true;
        else if (mod === "Shift") hasShift = true;
        else if (mod === "Alt") hasAlt = true;
    }
    const mods = [];
    if (hasSuper) mods.push("Super");
    if (hasCtrl) mods.push("Ctrl");
    if (hasShift) mods.push("Shift");
    if (hasAlt) mods.push("Alt");
    mods.push(prettifyKey(parts.keyRaw));
    return mods.join(" + ");
}

function hasSuperModifier(rawKey) {
    const parts = keyParts(rawKey).modifiers;
    return parts.indexOf("Mod") !== -1 || parts.indexOf("Super") !== -1;
}

function parseNiriHotkeys(text) {
    const block = extractBindsBlock(text);
    if (block === null) return { entries: [] };
    const binds = parseBinds(block);
    const entries = [];
    const consumed = new Set();

    // niri hides an action entirely when it has a hotkey-overlay-title=null
    // bind and no bind with a custom title for the same action.
    const nullHidden = new Set();
    const customShown = new Set();
    for (const bind of binds) {
        if (!bind.hasCustomTitle) continue;
        if (bind.customTitle === null) nullHidden.add(bind.identity);
        else customShown.add(bind.identity);
    }
    function isHidden(bind) {
        return nullHidden.has(bind.identity) && !customShown.has(bind.identity);
    }

    function findFirst(predicate) {
        for (const bind of binds) {
            if (isHidden(bind)) continue;
            if (predicate(bind)) return bind;
        }
        return null;
    }

    function add(key, action, bind) {
        entries.push({ key: key, action: action });
        if (bind) consumed.add(bind.identity);
    }

    // Self entry: the config binds a spawn-sh command to open this overlay
    // with the custom title "Show Important Hotkeys" (or still uses niri's
    // built-in show-hotkey-overlay action).
    let self = findFirst(function(b) {
        return b.actionName === "show-hotkey-overlay";
    });
    if (!self) {
        self = findFirst(function(b) {
            return b.hasCustomTitle && b.customTitle === "Show Important Hotkeys";
        });
    }
    if (self) {
        add(formatKey(self.rawKey), "Show Important Hotkeys", self);
    } else {
        entries.push({ key: "(not bound)", action: "Show Important Hotkeys" });
    }

    const important = [
        ["quit", "Exit niri"],
        ["close-window", "Close Focused Window"],
        ["focus-column-left", "Focus Column to the Left"],
        ["focus-column-right", "Focus Column to the Right"],
        ["move-column-left", "Move Column Left"],
        ["move-column-right", "Move Column Right"],
        ["focus-workspace-down", "Switch Workspace Down"],
        ["focus-workspace-up", "Switch Workspace Up"],
    ];
    for (const item of important) {
        const bind = findFirst(function(b) { return b.actionName === item[0]; });
        if (bind) add(formatKey(bind.rawKey), item[1], bind);
        else entries.push({ key: "(not bound)", action: item[1] });
    }

    // Prefer move-column-to-workspace-{down,up}, fall back to move-window-...
    const workspaceMoves = [
        [["move-column-to-workspace-down", "Move Column to Workspace Down"],
         ["move-window-to-workspace-down", "Move Window to Workspace Down"]],
        [["move-column-to-workspace-up", "Move Column to Workspace Up"],
         ["move-window-to-workspace-up", "Move Window to Workspace Up"]],
    ];
    for (const candidates of workspaceMoves) {
        let done = false;
        for (const candidate of candidates) {
            const bind = findFirst(function(b) { return b.actionName === candidate[0]; });
            if (bind) {
                add(formatKey(bind.rawKey), candidate[1], bind);
                done = true;
                break;
            }
        }
        if (!done) {
            entries.push({ key: "(not bound)", action: candidates[0][1] });
        }
    }

    const rest = [
        ["switch-preset-column-width", "Switch Preset Column Widths"],
        ["maximize-column", "Maximize Column"],
        ["consume-or-expel-window-left", "Consume or Expel Window Left"],
        ["consume-or-expel-window-right", "Consume or Expel Window Right"],
        ["toggle-window-floating", "Move Window Between Floating and Tiling"],
        ["switch-focus-between-floating-and-tiling", "Switch Focus Between Floating and Tiling"],
        ["toggle-overview", "Open the Overview"],
    ];
    for (const item of rest) {
        const bind = findFirst(function(b) { return b.actionName === item[0]; });
        if (bind) add(formatKey(bind.rawKey), item[1], bind);
        else entries.push({ key: "(not bound)", action: item[1] });
    }

    const screenshot = findFirst(function(b) {
        return /^screenshot/.test(b.actionName);
    });
    if (screenshot) {
        add(formatKey(screenshot.rawKey), "Take a Screenshot", screenshot);
    } else {
        entries.push({ key: "(not bound)", action: "Take a Screenshot" });
    }

    // Actions with an explicit hotkey-overlay-title, in config order.
    for (const bind of binds) {
        if (!bind.hasCustomTitle || bind.customTitle === null) continue;
        if (consumed.has(bind.identity)) continue;
        add(formatKey(bind.rawKey), bind.customTitle, bind);
    }

    // Spawn actions bound with Mod/Super (excluding wheel/touchpad triggers).
    for (const bind of binds) {
        if (bind.actionName !== "spawn" && bind.actionName !== "spawn-sh") continue;
        if (isHidden(bind)) continue;
        if (!hasSuperModifier(bind.rawKey)) continue;
        if (isScrollTrigger(keyParts(bind.rawKey).keyRaw)) continue;
        if (consumed.has(bind.identity)) continue;
        const quoted = firstQuoted(bind.argsRaw);
        const command = (bind.actionName === "spawn-sh"
            ? quoted.split(/\s+/)[0]
            : quoted) || "";
        add(formatKey(bind.rawKey), command ? "Spawn " + command : "Spawn", bind);
    }

    return { entries: entries };
}
