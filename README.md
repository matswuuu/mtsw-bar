# mtsw-bar
Quickshell bar

## Configuration

Settings are read from `~/.config/mtsw-bar/config.json` (see `src/config/Config.qml` for defaults).

### Widget positions

Widgets shown in the bar are configurable under `bar.widgets`. Each section
(`left`, `center`, `right`) is an ordered list of widget names; unknown names
are ignored. Omitting `bar.widgets` keeps the default layout; when it is set,
sections that are not listed are left empty.

```json
{
  "bar": {
    "widgets": {
      "left": ["resource"],
      "center": ["clock"],
      "right": ["sound", "system", "tray"]
    }
  }
}
```

Widget names are case-insensitive. Both short names and QML type names are
accepted (e.g. `"clock"` or `"ClockWidget"`, `"resource"` or `"ResourceBlock"`).

Available widgets:

| Name | Widget |
| --- | --- |
| `resource` | `ResourceBlock` — CPU / GPU / memory block |
| `clock` | `ClockWidget` |
| `sound` | `SoundWidget` — MPRIS + volume |
| `system` | `System` — language, battery, network, light, bluetooth |
| `tray` | `Tray` — system tray |
| `battery` | `BatteryWidget` |
| `bluetooth` | `BluetoothWidget` |
| `calendar` | `CalendarWidget` |
| `language` | `LanguageWidget` |
| `light` | `LightWidget` |
| `network` | `NetworkWidget` |
| `mpris` | `MprisWidget` |
| `cpu` | `CpuWidget` |
| `gpu` | `GpuWidget` |
| `memory` | `MemoryWidget` |
| `weather` | `WeatherWidget` — current weather, 24h tooltip, 7-day forecast |

### Weather widget

The widget shows the current weather emoji and temperature in the bar. Hovering
it opens a popup with the next 24 hours (starting from the current hour) and a
7-day forecast with separate day/night conditions and min/max temperatures.
Forecast data comes from the free [Open-Meteo](https://open-meteo.com/) API.

Location resolution is configured with `bar.weather.location.source`:

| Source | Description |
| --- | --- |
| `"ip"` (default) | Location from an IP geolocation API (`http://ip-api.com/json`) |
| `"gps"` | Qt Positioning (`PositionSource`, e.g. the `geoclue2` backend); requires the `QtPositioning` QML module (bundled in the Nix packages); falls back to IP if no fix is available within 20 seconds |
| `"static"` | Fixed `latitude` / `longitude` from the config |

```json
{
  "bar": {
    "weather": {
      "location": {
        "source": "static",
        "latitude": 50.4501,
        "longitude": 30.5234,
        "name": "Kyiv"
      },
      "unit": "celsius",
      "updateInterval": 600
    }
  }
}
```

Options:

- `location.source`: `ip`, `gps` or `static` (aliases: `api`, `qt`, `manual`).
- `location.latitude` / `location.longitude`: coordinates for `static` mode
  (also used as a fallback for the other modes).
- `location.name`: label shown in the popup; for `ip` mode it is looked up
  automatically when omitted.
- `location.plugin`: optional Qt Positioning backend name (e.g. `geoclue2`).
- `location.updateInterval`: GPS update interval in milliseconds (default `60000`).
- `location.apiUrl`: optional custom IP geolocation endpoint returning
  `lat`, `lon`, `city`, `regionName` and `country`.
- `unit`: `celsius` (default) or `fahrenheit` (aliases: `c`, `f`, `metric`, `imperial`).
- `updateInterval`: forecast refresh interval in seconds (default `600`).
- `apiUrl`: optional custom Open-Meteo-compatible forecast endpoint.
