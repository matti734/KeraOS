import QtQuick
Column { id: p; width: parent ? parent.width : 0; spacing: 18
    readonly property var list: Sys.prefs.widgets || [{ id: "trash", type: "trash", x: 0.015, y: 0.025 }]
    readonly property var spots: ({ clock: [0.04, 0.2], weather: [0.7, 0.05], music: [0.7, 0.34], system: [0.04, 0.52], calendar: [0.45, 0.05], trash: [0.015, 0.025] })
    function has(t) { return list.some(w => w.type === t) }
    function set(t, on) { Sys.setPref("widgets", on ? list.concat([{ id: t + Date.now(), type: t, x: spots[t][0], y: spots[t][1] }]) : list.filter(w => w.type !== t)) }
    property var found: []
    function search(q) { if (q.length < 2) { found = []; return } const x = new XMLHttpRequest(); x.onreadystatechange = () => { if (x.readyState === 4 && x.status === 200) found = (JSON.parse(x.responseText).results || []) }; x.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=5&name=" + encodeURIComponent(q)); x.send() }
    Group { title: "On the desktop"
        Repeater { model: [["clock", "schedule", "Clock", "Uses your clock style"], ["weather", "partly_cloudy_day", "Weather", "From Open-Meteo, needs internet"], ["music", "music_note", "Music", "Shows and controls what is playing"], ["system", "monitoring", "System", "Processor, memory and storage"], ["calendar", "calendar_month", "Calendar", "This month"], ["trash", "delete", "Trash", "Opens deleted files"]]
            ListRow { required property var modelData; icon: modelData[1]; title: modelData[2]; sub: modelData[3]; toggle: true; checked: p.has(modelData[0]); onToggled: v => p.set(modelData[0], v) } } }
    Txt { x: 8; width: parent.width - 16; wrapMode: Text.Wrap; color: Theme.dim; font.pixelSize: 13; text: "Drag a widget to move it. Right-click or hold it to remove it." }
    Group { title: "Weather"
        ListRow { icon: "location_on"; title: "Place"; value: (Sys.prefs.weatherPlace || { name: "Rome" }).name }
        ListRow { icon: "thermostat"; title: "Use Fahrenheit"; toggle: true; checked: !!Sys.prefs.fahrenheit; onToggled: v => Sys.setPref("fahrenheit", v) } }
    Field { width: parent.width; icon: "search"; placeholderText: "Search for your town"; onTextChanged: { st.q = text.trim(); st.restart() } }
    Timer { id: st; property string q; interval: 400; onTriggered: p.search(q) }
    Group { visible: p.found.length > 0; Repeater { model: p.found; ListRow { required property var modelData; height: 56; link: true; title: modelData.name; sub: [modelData.admin1, modelData.country].filter(x => x).join(", "); onClicked: { Sys.setPref("weatherPlace", { name: modelData.name, lat: modelData.latitude, lon: modelData.longitude }); p.found = [] } } } } }
