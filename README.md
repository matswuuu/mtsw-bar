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
