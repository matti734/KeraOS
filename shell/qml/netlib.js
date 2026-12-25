.pragma library
// nmcli -t escapes ':' as '\:'
function split(l) { return l.replace(/\\\\/g, "\u0001").replace(/\\:/g, "\u0002").split(":").map(s => s.replace(/\u0002/g, ":").replace(/\u0001/g, "\\")) }
function parseWifi(o) {
    const best = {}
    for (const l of o.split("\n")) { if (!l) continue; const f = split(l); if (!f[1]) continue
        const n = { active: f[0] === "*", ssid: f[1], signal: parseInt(f[2]) || 0, secure: f[3] !== "" && f[3] !== "--", ent: f[3].indexOf("802.1X") >= 0 }
        if (!best[n.ssid] || n.active || (!best[n.ssid].active && n.signal > best[n.ssid].signal)) best[n.ssid] = n }
    return Object.values(best).sort((a, b) => b.active - a.active || b.signal - a.signal)
}
function wifiIcon(s) { return s > 75 ? "signal_wifi_4_bar" : s > 50 ? "network_wifi_3_bar" : s > 25 ? "network_wifi_2_bar" : "network_wifi_1_bar" }
function netIcon(n) { return n.type === "ethernet" ? "lan" : n.type === "wifi" ? wifiIcon(n.signal || 80) : n.wifi ? "signal_wifi_off" : "public_off" }
function volIcon(v, m) { return m || v <= 0.001 ? "volume_off" : v < 0.5 ? "volume_down" : "volume_up" }
function batIcon(p, c) { if (c) return "battery_charging_full"; const i = Math.round(p / 100 * 7); return i >= 7 ? "battery_full" : "battery_" + i + "_bar" }
function dur(s) { const h = Math.floor(s / 3600), m = Math.round(s % 3600 / 60); return h ? h + " h " + m + " min" : m + " min" }
// Where this PC is: the town picked for the weather, or else the city of the time zone.
function place(Sys) {
    const w = Sys.prefs.weatherPlace; if (w) return { lat: w.lat, lon: w.lon }
    const tz = Sys.read("/etc/timezone").trim(), l = Sys.read("/usr/share/zoneinfo/zone.tab").split("\n").find(x => x.split("\t")[2] === tz), m = l && l.split("\t")[1].match(/^([+-])(\d\d)(\d\d)(\d\d)?([+-])(\d\d\d)(\d\d)(\d\d)?$/)
    return m ? { lat: (m[1] === "-" ? -1 : 1) * (+m[2] + m[3] / 60), lon: (m[5] === "-" ? -1 : 1) * (+m[6] + m[7] / 60) } : { lat: 41.89, lon: 12.51 }
}
