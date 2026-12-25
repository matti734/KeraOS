import QtQuick
// Current weather and three days from Open-Meteo (no key needed).
QtObject { id: w
    property var data: null
    property string error: ""
    readonly property var place: Sys.prefs.weatherPlace || ({ name: "Rome", lat: 41.89, lon: 12.51 })
    onPlaceChanged: { data = null; load() }
    function load() {
        const x = new XMLHttpRequest()
        x.onreadystatechange = () => { if (x.readyState !== 4) return
            if (x.status === 200) { try { w.data = JSON.parse(x.responseText); w.error = "" } catch (e) { w.error = "Weather is unavailable" } } else w.error = "No internet connection" }
        x.open("GET", "https://api.open-meteo.com/v1/forecast?latitude=" + place.lat + "&longitude=" + place.lon + "&current=temperature_2m,weather_code,is_day&daily=temperature_2m_max,temperature_2m_min,weather_code&timezone=auto&forecast_days=4" + (Sys.prefs.fahrenheit ? "&temperature_unit=fahrenheit" : ""))
        x.send() }
    readonly property bool f: !!Sys.prefs.fahrenheit
    onFChanged: load()
    function icon(c, day) { return c === 0 ? (day === 0 ? "clear_night" : "sunny") : c <= 2 ? (day === 0 ? "partly_cloudy_night" : "partly_cloudy_day") : c === 3 ? "cloud" : c <= 48 ? "foggy" : c <= 67 ? "rainy" : c <= 77 ? "weather_snowy" : c <= 82 ? "rainy" : c <= 86 ? "weather_snowy" : "thunderstorm" }
    function words(c) { return c === 0 ? "Clear" : c <= 2 ? "Partly cloudy" : c === 3 ? "Cloudy" : c <= 48 ? "Fog" : c <= 57 ? "Drizzle" : c <= 67 ? "Rain" : c <= 77 ? "Snow" : c <= 82 ? "Showers" : c <= 86 ? "Snow showers" : "Thunderstorm" }
    property Timer t: Timer { interval: w.data ? 900000 : 20000; running: true; repeat: true; triggeredOnStart: true; onTriggered: w.load() } }
