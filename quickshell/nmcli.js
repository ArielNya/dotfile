// Parses `nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list` into one entry per SSID.
// nmcli escapes ':' and '\' inside fields with a backslash.
function splitFields(line) {
    const out = [];
    let cur = "";
    for (let i = 0; i < line.length; i++) {
        const c = line[i];
        if (c === "\\" && i + 1 < line.length) cur += line[++i];
        else if (c === ":") { out.push(cur); cur = ""; }
        else cur += c;
    }
    out.push(cur);
    return out;
}

function parseWifiList(text) {
    const bySsid = {};
    for (const line of text.split("\n")) {
        if (!line) continue;
        const f = splitFields(line);
        const net = { active: f[0] === "*", ssid: f[1], signal: Number(f[2]) || 0, secure: !!f[3] && f[3] !== "--" };
        if (!net.ssid) continue; // hidden networks
        const prev = bySsid[net.ssid];
        if (!prev || net.active || (!prev.active && net.signal > prev.signal)) bySsid[net.ssid] = net;
    }
    return Object.values(bySsid).sort((a, b) => (b.active - a.active) || (b.signal - a.signal));
}

if (typeof module !== "undefined") module.exports = { splitFields, parseWifiList };
