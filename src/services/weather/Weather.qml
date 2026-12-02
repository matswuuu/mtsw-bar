pragma Singleton

import QtCore
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services.weather

// Weather data provider backed by the free Open-Meteo forecast API.
// Location can be resolved with Qt Positioning (GPS), an IP geolocation
// API, or fixed coordinates from the config.
Singleton {
    id: root

    // "loading" | "ready" | "error"
    property string status: "loading"
    property var latitude: settings.latitude
    property var longitude: settings.longitude
    property string locationName: settings.name

    property var current: ({})
    property var hourly: []
    property var daily: []

    readonly property var settings: root.readSettings()
    readonly property string unitSymbol: settings.unit === "fahrenheit" ? "°F" : "°C"
    readonly property string speedUnit: settings.unit === "fahrenheit" ? "mph" : "km/h"
    readonly property string currentEmoji: root.status === "ready" ? (root.current.emoji || "❔") : "⏳"
    readonly property string temperatureText: root.status === "ready"
        ? root.formatTemperature(root.current.temperature)
        : "--" + root.unitSymbol
    readonly property string currentHourTime: root.current.time
        ? String(root.current.time).slice(0, 13) + ":00" : ""
    readonly property string todayDate: root.daily.length > 0 ? root.daily[0].date : ""

    function readSettings() {
        const bar = (Config.config && Config.config.bar && typeof Config.config.bar === "object")
            ? Config.config.bar : {};
        const cfg = (bar.weather && typeof bar.weather === "object") ? bar.weather : {};
        const loc = (cfg.location && typeof cfg.location === "object") ? cfg.location : {};

        const latitude = root.toNumber(loc.latitude, NaN);
        const longitude = root.toNumber(loc.longitude, NaN);

        return {
            source: root.normalizeSource(loc.source || cfg.locationSource, latitude, longitude),
            latitude: latitude,
            longitude: longitude,
            name: typeof loc.name === "string" ? loc.name
                : (typeof cfg.locationName === "string" ? cfg.locationName : ""),
            plugin: typeof loc.plugin === "string" ? loc.plugin : "",
            gpsInterval: root.toNumber(loc.updateInterval, 60000),
            unit: root.normalizeUnit(cfg.unit || cfg.temperatureUnit || cfg.measurementUnit),
            updateInterval: root.toNumber(cfg.updateInterval, 600),
            apiUrl: typeof cfg.apiUrl === "string" && cfg.apiUrl
                ? cfg.apiUrl : "https://api.open-meteo.com/v1/forecast",
            ipUrl: typeof loc.apiUrl === "string" && loc.apiUrl
                ? loc.apiUrl : "http://ip-api.com/json"
        };
    }

    function normalizeSource(value, latitude, longitude) {
        const key = String(value || "").toLowerCase().replace(/[\s_\-]/g, "");
        if (["gps", "qt", "qtpositioning", "geoclue", "geoclue2"].includes(key)) return "gps";
        if (["static", "fixed", "manual", "coordinates", "coord"].includes(key)) return "static";
        if (["ip", "api", "ipapi", "geoip", "ipgeolocation", "basedonapi"].includes(key)) return "ip";
        return isFinite(latitude) && isFinite(longitude) ? "static" : "ip";
    }

    function normalizeUnit(value) {
        const key = String(value || "").toLowerCase();
        if (["f", "fah", "fahrenheit", "imperial"].includes(key)) return "fahrenheit";
        return "celsius";
    }

    function toNumber(value, fallback) {
        if (value === null || value === undefined || value === "") return fallback;
        const result = Number(value);
        return isFinite(result) ? result : fallback;
    }

    function number(value) {
        const result = Number(value);
        return isFinite(result) ? result : 0;
    }

    function hasCoordinates() {
        return typeof root.latitude === "number" && isFinite(root.latitude)
            && typeof root.longitude === "number" && isFinite(root.longitude);
    }

    function formatTemperature(value) {
        return Math.round(number(value)) + root.unitSymbol;
    }

    function weekdayLabel(date) {
        const parsed = new Date(String(date) + "T12:00:00");
        if (isNaN(parsed.getTime())) return String(date);
        return parsed.toLocaleDateString(Qt.locale(), "ddd");
    }

    function restart(process) {
        process.running = false;
        process.running = true;
    }

    function resolveLocation() {
        root.status = "loading";
        root.latitude = settings.latitude;
        root.longitude = settings.longitude;
        root.locationName = settings.name;

        if (settings.source === "gps") {
            root.syncGps();
            gpsTimeout.restart();
            return;
        }

        if (settings.source === "ip") {
            root.resolveViaIp();
            return;
        }

        if (root.hasCoordinates()) root.fetchWeather();
        else root.status = "error";
    }

    function resolveViaIp() {
        if (!settings.ipUrl) {
            root.status = "error";
            return;
        }
        ipProcess.command = ["curl", "-sS", "--max-time", "15", settings.ipUrl];
        restart(ipProcess);
    }

    function fetchWeather() {
        if (!root.hasCoordinates()) {
            root.status = "error";
            return;
        }
        if (root.status !== "ready") root.status = "loading";

        const query = [
            "latitude=" + root.latitude.toFixed(4),
            "longitude=" + root.longitude.toFixed(4),
            "current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,wind_speed_10m",
            "hourly=temperature_2m,weather_code,precipitation_probability,is_day",
            "daily=weather_code,temperature_2m_max,temperature_2m_min",
            "temperature_unit=" + settings.unit,
            "wind_speed_unit=" + (settings.unit === "fahrenheit" ? "mph" : "kmh"),
            "timezone=auto",
            "forecast_days=7"
        ].join("&");

        weatherProcess.command = ["curl", "-sS", "--max-time", "20", settings.apiUrl + "?" + query];
        restart(weatherProcess);
    }

    function applyWeather(text) {
        const data = JSON.parse(text);
        if (!data || !data.current || !data.hourly || !data.daily) {
            throw new Error("incomplete forecast response");
        }

        const current = data.current;
        const hourlyTimes = data.hourly.time || [];
        const temperatures = data.hourly.temperature_2m || [];
        const weatherCodes = data.hourly.weather_code || [];
        const precipitation = data.hourly.precipitation_probability || [];
        const isDayFlags = data.hourly.is_day || [];

        // Open-Meteo returns local times for the requested location, so the
        // current hour can be matched as a string without timezone conversion.
        const currentHour = String(current.time || "").slice(0, 13) + ":00";
        let start = hourlyTimes.indexOf(currentHour);
        if (start < 0) start = 0;

        const hours = [];
        for (let i = start; i < hourlyTimes.length && hours.length < 24; ++i) {
            const code = weatherCodes[i];
            hours.push({
                time: hourlyTimes[i],
                label: String(hourlyTimes[i]).slice(11, 16),
                temperature: number(temperatures[i]),
                code: code,
                emoji: WeatherCodes.emoji(code, isDayFlags.length ? Boolean(isDayFlags[i]) : true),
                precipitation: number(precipitation[i])
            });
        }

        const dailyTimes = data.daily.time || [];
        const dailyCodes = data.daily.weather_code || [];
        const maxTemperatures = data.daily.temperature_2m_max || [];
        const minTemperatures = data.daily.temperature_2m_min || [];
        const days = [];

        for (let i = 0; i < dailyTimes.length && days.length < 7; ++i) {
            const date = dailyTimes[i];
            let nightIndex = hourlyTimes.indexOf(date + "T22:00");
            if (nightIndex < 0) nightIndex = Math.min(hourlyTimes.length - 1, (i + 1) * 24 - 2);

            const nightCode = weatherCodes[nightIndex];
            days.push({
                date: date,
                label: root.weekdayLabel(date),
                dayCode: dailyCodes[i],
                nightCode: nightCode,
                dayEmoji: WeatherCodes.emoji(dailyCodes[i], true),
                nightEmoji: WeatherCodes.emoji(nightCode, false),
                max: number(maxTemperatures[i]),
                min: number(minTemperatures[i])
            });
        }

        root.current = {
            time: current.time || "",
            temperature: number(current.temperature_2m),
            apparentTemperature: number(current.apparent_temperature),
            humidity: number(current.relative_humidity_2m),
            windSpeed: number(current.wind_speed_10m),
            code: current.weather_code,
            isDay: Boolean(current.is_day),
            emoji: WeatherCodes.emoji(current.weather_code, current.is_day)
        };
        root.hourly = hours;
        root.daily = days;
        root.status = "ready";
    }

    // Config values are loaded asynchronously, so give FileView a moment to
    // settle before resolving the location and requesting the forecast.
    Timer {
        id: initTimer
        interval: 100
        onTriggered: root.resolveLocation()
    }

    Component.onCompleted: initTimer.restart()
    onSettingsChanged: initTimer.restart()

    Timer {
        interval: Math.max(60, root.settings.updateInterval) * 1000
        running: true
        repeat: true
        onTriggered: root.fetchWeather()
    }

    // Fall back to IP geolocation (or configured coordinates) if the Qt
    // Positioning backend cannot provide a fix in time.
    Timer {
        id: gpsTimeout
        interval: 20000
        onTriggered: {
            if (settings.source !== "gps") return;
            if (root.hasCoordinates()) root.fetchWeather();
            else root.resolveViaIp();
        }
    }

    Loader {
        id: gpsLoader
        active: settings.source === "gps"
        source: "GpsSource.qml"

        onLoaded: root.syncGps()
    }

    Connections {
        target: gpsLoader.item
        ignoreUnknownSignals: true

        function onFixReceived(latitude, longitude) {
            root.handleGpsFix(latitude, longitude);
        }
    }

    function syncGps() {
        const item = gpsLoader.item;
        if (!item) return;
        item.updateInterval = root.settings.gpsInterval;
        item.name = root.settings.plugin;
        item.active = true;
    }

    function handleGpsFix(latitude, longitude) {
        if (typeof latitude !== "number" || !isFinite(latitude)) return;
        if (typeof longitude !== "number" || !isFinite(longitude)) return;

        gpsTimeout.stop();

        if (root.status === "ready" && Math.abs(latitude - root.latitude) < 0.001
            && Math.abs(longitude - root.longitude) < 0.001) return;

        root.latitude = latitude;
        root.longitude = longitude;
        if (!root.locationName) root.locationName = "GPS";
        root.fetchWeather();
    }

    Process {
        id: ipProcess

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const info = JSON.parse(this.text.trim());
                    const latitude = root.toNumber(info.lat, NaN);
                    const longitude = root.toNumber(info.lon, NaN);
                    if (!isFinite(latitude) || !isFinite(longitude)) {
                        throw new Error("location missing from response");
                    }

                    root.latitude = latitude;
                    root.longitude = longitude;
                    if (!settings.name) {
                        const parts = [info.city, info.regionName || info.region, info.country]
                            .filter(part => typeof part === "string" && part.length > 0);
                        root.locationName = parts.join(", ");
                    }
                    root.fetchWeather();
                } catch (e) {
                    console.error("Weather: failed to resolve location via IP:", e);
                    if (root.hasCoordinates()) root.fetchWeather();
                    else root.status = "error";
                }
            }
        }

        onExited: function(exitCode) {
            if (exitCode !== 0 && root.status === "loading" && !root.hasCoordinates()) {
                root.status = "error";
            }
        }
    }

    Process {
        id: weatherProcess

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.applyWeather(this.text.trim());
                } catch (e) {
                    console.error("Weather: failed to parse forecast:", e);
                    // Keep the last successfully received data on a failed refresh.
                    if (root.status !== "ready") root.status = "error";
                }
            }
        }

        onExited: function(exitCode) {
            if (exitCode !== 0 && root.status === "loading") root.status = "error";
        }
    }
}
