# Material 3 refactor — design

Date: 2026-10-27
Status: draft, awaiting approval

## Intent

Move the whole bar (every visible widget, popup, and OSD) onto Material 3:
generated color roles, shape scale, type scale, state layers, motion, and
Material Symbols icons. Colors stop being a fixed Catppuccin Macchiato palette
and are **generated**, either from the current wallpaper or from a seed color,
Material You style. The reference look is end-4's illogical-impulse
Quickshell config (dots-hyprland), which this repo's element names already
borrow from.

Today every file styles itself by hand against an ad-hoc palette
(`backgroundColor`, `backgroundColor2`, `interactiveColor`, `textColor`,
`textColor2`, `red`, `yellow`, `green`), one radius (15), one margin (7), and
always-bold 14px text. Controls (switch, slider, icon button, progress, search
field, list rows, scrollbars, tooltip) are re-drawn per file, often with
hardcoded colors (`"white"`, `"red"`, `"#4aa3ff"`, `Material.Green`, …).

## Goals

1. **Color engine**: produce the full M3 color-role set (49 roles plus
   harmonized `green`/`yellow` custom colors) from either the awww wallpaper
   or a seed color, apply it live, and recolor when the wallpaper changes.
2. **Design tokens**: one theme singleton exposing color roles, shape, type,
   motion, state-layer, and bar-size tokens. No file defines its own colors,
   radii, font sizes, or animation curves after this.
3. **M3 component set** in `qs.element`, hand-built (no Qt Material style),
   compact enough for a 32px bar.
4. **Restyle every visible widget** onto those components and tokens.
5. **Icons**: one mechanism, Material Symbols Rounded (variable font) by
   ligature name, everywhere. No Nerd Font glyphs, no codepoint map.
6. **Delete dead code** (list below).
7. **Fix the bugs that break what's on screen** in the files being restyled
   (list below).

## Non-goals

- WallpaperSwitcher module (separate, later project). This design only leaves
  it a hook (IPC reload).
- Wi-Fi panel / Wi-Fi backend, app launcher. Their files are deleted, not
  rebuilt.
- Changing interaction models: hover popups stay hover popups with the same
  timing logic, clipboard stays an IPC-toggled overlay, OSDs stay as-is.
- Translating currently hardcoded English strings (new strings introduced by
  this work do go through `I18n`).
- Live-reloading `config.json` (theme settings take effect on restart, like
  every other setting today).
- Service-level bugs that don't affect what's drawn (see "Known, not fixed").

## Anti-goals (would make it a failure even if it "works")

- The bar gets taller or chunkier than today. M3 component specs are
  phone-sized; inside the bar everything must stay at today's density (32px
  bar, ~14px text, ~18px icons).
- Any hardcoded color left in UI code, or any text unreadable in either dark
  or light mode.
- A flash of wrong/default colors on every startup.
- The bar failing to start, or rendering unstyled, when matugen or awww is
  missing or fails. It must degrade to a sane palette.

## Constraints (verified on the target machine)

- Quickshell 0.3.2, Qt 6.12 (supports `font.variableAxes` for variable fonts).
- `awww query` prints one line per output, e.g.
  `: DP-1: 1920x1080, scale: 1, currently displaying: image: /path/to/img.jpeg`.
  (awww also writes `~/.cache/awww/<version>/<output>` with the path on line 3,
  but the version directory changes between releases; don't rely on it.)
- `matugen` 4.2.0 is in nixpkgs. Verified invocations:
  - `matugen image <path> --prefer saturation --dry-run -q -j hex -m dark`
    (without `--prefer` it fails when not attached to a terminal).
  - `matugen color hex "#c6a0f6" --dry-run -q -j hex -m dark`
  - Options: `-t scheme-tonal-spot|scheme-content|scheme-expressive|scheme-fidelity|scheme-fruit-salad|scheme-monochrome|scheme-neutral|scheme-rainbow|scheme-vibrant`,
    `-m dark|light`, `--contrast -1..1`, `-c <config.toml>`.
  - Output JSON: `colors.<role>.{dark,light,default}.color`, roles in
    snake_case (`primary`, `on_primary`, `surface_container_high`, …).
    ~0.3s per run.
  - Custom colors work through a config file passed with `-c`. The file must
    contain an (empty) `[templates]` table:
    ```toml
    [config]

    [templates]

    [config.custom_colors]
    green = "#a6da95"
    yellow = "#eed49f"
    ```
    This adds `green`, `on_green`, `green_container`, `on_green_container`
    (same for `yellow`), harmonized toward the scheme.
- `pkgs.material-symbols` in nixpkgs ships
  `MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf`, family name
  `Material Symbols Rounded` (~11 MB per style, 34 MB for all three).
- The project is deployed via two Nix modules: `hm-mtsw-bar.nix` (Home
  Manager: copies `src/` to `~/.config/mtsw-bar/src`, runs a systemd user
  service) and `module.nix` (NixOS: `/etc/xdg/quickshell`).
- There are no automated tests in the repo.

## Approaches considered

**Color generation**

- **A. matugen (chosen).** The bar runs matugen as a process on the
  wallpaper or seed and parses its JSON. Accurate (Material's own color
  algorithms), every role, dark/light, scheme variants, custom-color
  harmonization; one new Nix dependency.
- B. Python + `materialyoucolor` (end-4's way). Python is already used for
  the Tapo light, but the library isn't installed and needs packaging;
  slower, more glue, no gain over matugen.
- C. Port Material color math to QML JS. No dependency, but a large port, and
  extracting colors from an image in QML JS is slow and fragile.

**Components**

- **X. Own M3 components in `qs.element` (chosen).** Full control over
  density and look; matches end-4.
- Y. Qt Quick Controls Material style. Accepts only a handful of colors
  (most generated roles go unused), phone-sized, hard to compact; restyling
  it piecemeal turns into X anyway.

The user picked **A + X**.

## Decisions made with the user

- Colors are generated, from **both** sources: wallpaper (via awww) and a
  seed color in `config.json`.
- awww is the wallpaper setter; the future WallpaperSwitcher will drive it.
- Reference look: end-4 illogical-impulse.
- Scope this round: color engine + full restyle. WallpaperSwitcher later.
- Delete the six never-instantiated files (below).
- Text font stays **JetBrainsMono Nerd Font** (monospace keeps bar items from
  changing width as values change), configurable via `theme.font`, but text
  follows the M3 type scale's sizes and weights (Medium for labels/titles,
  Regular for body) instead of always Bold.
- The tray right-click menu is a **themed M3 menu** (`StyledMenu`), not the
  platform's native menu.

## Design

### 1. Configuration

New top-level `theme` block in `config.json` (defaults merged by
`Config.mergeDefaults` like everything else):

```json
"theme": {
  "source": "wallpaper",
  "seed": "#c6a0f6",
  "mode": "dark",
  "scheme": "tonal-spot",
  "contrast": 0,
  "monitor": "",
  "font": "JetBrainsMono Nerd Font"
}
```

- `source`: `"wallpaper"` or `"seed"`.
- `seed`: used when `source` is `"seed"`, and as the fallback when wallpaper
  extraction isn't possible (awww missing, no image, matugen error).
  Default is today's accent lavender so the out-of-box look stays close.
- `mode`: `"dark"` or `"light"`.
- `scheme`: matugen scheme name without the `scheme-` prefix.
- `contrast`: passed to `--contrast`.
- `monitor`: output whose wallpaper drives the palette; `""` means the first
  entry of `config.monitors` that awww reports, else the first line awww
  reports. One palette for the whole bar on all monitors.
- `font`: text font family (default JetBrainsMono Nerd Font, chosen by the
  user).

`bar.tray.colorizationColor` default changes from `"#ffffff"` to `""`,
meaning "follow the theme" (`onSurface`). An explicit value still wins.

### 2. Color engine (`ColorScheme` service)

New singleton, e.g. `src/services/theme/ColorScheme.qml` (module
`qs.services.theme`), plus `src/theme/matugen.toml` with the custom colors
shown above.

Flow:

1. **Startup**: if `~/.cache/mtsw-bar/colors.json` exists, load it and apply
   immediately (no flash). Otherwise apply a built-in fallback palette baked
   into QML: the dark-mode output of `matugen color hex "#c6a0f6"` with the
   custom colors, pasted in as literals.
2. **Resolve source**: if `source == "wallpaper"`, run `awww query`, pick
   the line for the chosen monitor, take the path after `image: `. Anything
   other than an image path (error, `color:` fill, missing awww) → fall back
   to seed.
3. **Generate**: run matugen with `-c <src>/theme/matugen.toml`,
   `-t scheme-<scheme>`, `-m <mode>`, `--contrast <contrast>`,
   `--dry-run -q -j hex`, and either `image <path> --prefer saturation` or
   `color hex <seed>`. Read `colors.<role>[<mode>].color` for every role.
4. **Apply**: write into the theme's color properties (snake_case →
   camelCase: `surface_container_high` → `surfaceContainerHigh`). Palette
   changes cross-fade (`ColorAnimation`, medium4 = 400ms, standard easing)
   on the theme properties themselves, not per item.
5. **Cache**: write the parsed role map to `~/.cache/mtsw-bar/colors.json`
   together with the source key (image path or seed + mode/scheme/contrast),
   and skip regeneration when the key hasn't changed.
6. **Watch**: in wallpaper mode, poll `awww query` every 3s; regenerate only
   when the resolved image path changes.
7. **Hook**: `IpcHandler { target: "theme" }` with `reload()` so a script or
   the future WallpaperSwitcher can force immediate regeneration
   (`qs ipc call theme reload`).

Errors (matugen non-zero exit, unparsable JSON) are logged with
`console.warn` and the current palette stays in place.

Executable lookup: matugen path comes from env `MTSW_MATUGEN` (set by the
Nix modules to `${pkgs.matugen}/bin/matugen`), falling back to `matugen` on
`PATH`. awww is the user's own install; use `awww` on `PATH`.

### 3. Theme tokens (`Theme` singleton)

`Theme.qml` becomes a singleton in `qs.theme`, replacing the `Theme` type,
`Themes.qml`, and every `readonly property var theme: Themes.active`. Files
reference tokens directly (`Theme.color.surfaceContainer`). Grouped
sub-objects:

- **`Theme.color`**: all M3 roles in camelCase (`primary`, `onPrimary`,
  `primaryContainer`, `onPrimaryContainer`, `secondary…`, `tertiary…`,
  `error…`, `surface`, `surfaceDim`, `surfaceBright`,
  `surfaceContainerLowest…Highest`, `onSurface`, `onSurfaceVariant`,
  `surfaceVariant`, `outline`, `outlineVariant`, `inverseSurface`,
  `inverseOnSurface`, `inversePrimary`, `scrim`, `shadow`, `*Fixed*`, …) plus
  `green`, `onGreen`, `greenContainer`, `onGreenContainer`, and the same for
  `yellow`. Typed `color`, not `string`. Bound to `ColorScheme`.
- **`Theme.shape`** (M3 corner scale, px): `none 0`, `extraSmall 4`,
  `small 8`, `medium 12`, `large 16`, `largeIncreased 20`, `extraLarge 28`,
  `extraLargeIncreased 32`; `full` = height / 2 (helper or convention).
- **`Theme.type`** (M3 type scale, size / line height / weight):
  `headlineSmall 24/32/400`, `titleLarge 22/28/400`,
  `titleMedium 16/24/500`, `titleSmall 14/20/500`, `bodyLarge 16/24/400`,
  `bodyMedium 14/20/400`, `bodySmall 12/16/400`, `labelLarge 14/20/500`,
  `labelMedium 12/16/500`, `labelSmall 11/16/500`. Family from
  `config.theme.font`.
- **`Theme.motion`**:
  - durations (ms): `short1 50`, `short2 100`, `short3 150`, `short4 200`,
    `medium1 250`, `medium2 300`, `medium3 350`, `medium4 400`,
    `long1 450`, `long2 500`, `long3 550`, `long4 600`;
  - easing curves as `Easing.BezierSpline` arrays: `standard (0.2,0,0,1)`,
    `standardDecelerate (0,0,0,1)`, `standardAccelerate (0.3,0,1,1)`,
    `emphasizedDecelerate (0.05,0.7,0.1,1)`,
    `emphasizedAccelerate (0.3,0,0.8,0.15)`, `emphasized` (multi-segment
    spline approximation, as end-4 uses).
- **`Theme.state`**: `hover 0.08`, `focus 0.10`, `pressed 0.10`,
  `dragged 0.16`, `disabledContent 0.38`, `disabledContainer 0.12`,
  `scrim 0.32`.
- **Bar sizes**: `barHeight 32`, group padding, item spacing, bar icon size
  (18), bar text role (`labelLarge`). These keep today's density.
- **Helper**: `alpha(color, a)` (replaces `opacity()`).

### 4. Icons

- `MaterialSymbol` renders `Material Symbols Rounded` by ligature name with
  `fill` (0/1), `weight`, `grade`, and `iconSize` (also drives `opsz`) via
  `font.variableAxes`. Default color `onSurfaceVariant` (bar) /
  `onSurface` where the context needs it.
- Delete `src/theme/Icons.qml` and `src/fonts/MaterialIcons-Regular.ttf`.
- Font loading must not depend on fontconfig, otherwise running from the
  working tree without the font installed shows every icon as its ligature
  word and blows up the bar width. A `FontLoader` loads the file from env
  `MTSW_SYMBOLS_FONT`, which the Nix modules set to
  `${pkgs.material-symbols}/share/fonts/truetype/MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf`;
  if unset, it falls back to the system family `Material Symbols Rounded`.
  The Nix modules also install `pkgs.material-symbols` as a regular font
  package (NixOS: `fonts.packages`; Home Manager: `home.packages`).
- Replace every Nerd Font glyph and `Icons.*` codepoint with Symbols names,
  e.g.:
  - Bluetooth: `bluetooth_disabled`, `bluetooth`, `bluetooth_connected`,
    `bluetooth_searching`.
  - Network: `wifi_off`, `lan`, and `signal_wifi_0_bar`,
    `network_wifi_1_bar`, `network_wifi_2_bar`, `network_wifi_3_bar`,
    `signal_wifi_4_bar` for strength.
  - Clipboard: `search`, `close`, `content_paste`, `image`,
    `push_pin` (fill 1 when pinned, 0 when not), `clear_all`.
  - Sound/brightness/calendar/media: keep their current ligature names
    (they exist in Symbols).
- Service singletons (`Bluetooth`, `Network`, `Sound`, `Brightness`) keep
  owning which icon name to show; they just return Symbols names now.

### 5. Component set (`qs.element`)

All hand-built, all token-driven, all with M3 state layers. Specs follow the
current M3 guidelines (m3.material.io, including the 2025 "Expressive"
updates where a component changed, e.g. slider and linear progress), with a
compact size used inside the bar.

| Element | Replaces / used by | Notes |
|---|---|---|
| `StyledText` | all text | `role` property picks the type-scale entry (default `bodyMedium`); color default `onSurface`. Stops forcing Bold. |
| `MaterialSymbol` | all icons | See §4. |
| `StateLayer` | every interactive element | Overlay of the content color at hover/pressed opacity, clipped to the parent's shape, animated (short4). |
| `IconButton` | `SymbolButton`, chevrons, media skip/play, clear/pin/close buttons | Variants: standard, filled, tonal, outlined; toggle support; sizes: bar-compact and standard (40px container, 24px icon). |
| `StyledSwitch` | LightWidget switch | M3 switch: 52×32 track; off = `surfaceContainerHighest` track + `outline` border + 16px `outline` thumb; on = `primary` track + 24px `onPrimary` thumb; 28px when pressed. Optional check icon. |
| `StyledSlider` | LightWidget brightness | M3 slider: `primary` active track, `secondaryContainer` inactive track, bar-shaped handle with gaps. |
| `StyledProgressBar` | OSDs, media position | M3 linear progress: `primary` indicator, `secondaryContainer` track, gap, stop indicator; indeterminate mode kept. No more `QtQuick.Controls.Material`. |
| `Surface` (card) | every `WrapperRectangle` used as a card | `color` role + `shape` + optional elevation level (shadow via `RectangularShadow`, `shadow` role). |
| `BarGroup` | Resource/Clock/Sound/System/Tray pills | `surfaceContainer`, `shape.full`, bar padding. One container per group (no nested pills). |
| `StyledPopup` | hover popups | Same hover/timer/PopupManager logic. Content sits in a `Surface` (`surfaceContainer`, `shape.large`, elevation 2). Enter: fade + small scale/slide, `emphasizedDecelerate`, medium2. Exit: `emphasizedAccelerate`, short4. Fix the duplicate `on opacity` animations. |
| `SearchField` | ClipboardPopup search | M3 search bar: `surfaceContainerHigh`, `shape.full`, leading `search` icon, trailing clear `IconButton`, placeholder `onSurfaceVariant`. |
| `ListItem` | clipboard rows, language rows | M3 list item: leading/trailing slots, headline/supporting text, state layer, selected = `secondaryContainer`. |
| `Divider` | clipboard "──── Recent ────" | `outlineVariant` 1px, optional inset label (`labelSmall`). |
| `StyledScrollBar` | clipboard scrollbar | Thin, `onSurfaceVariant` at low alpha, `shape.full`. |
| `StyledToolTip` | UsageDiagram hover | M3 plain tooltip: `inverseSurface` / `inverseOnSurface`, `shape.extraSmall`, `bodySmall`. |
| `StyledMenu` | tray right-click (new) | M3 menu driven by Quickshell's `QsMenuOpener` over a `QsMenuHandle` (the tray item's `menu`). Popup window anchored at the tray item: `surfaceContainer`, `shape.extraSmall`–`small`, elevation 2. Entries: label (`labelLarge`), optional leading icon (the entry's `icon` image), disabled state (`disabledContent`), separators (`Divider`), checkbox / radio states (`buttonType` + `checkState`, drawn with Symbols `check_box`/`radio_button_checked` etc. or `check`), submenus (`hasChildren` → trailing `arrow_right`, opens a nested `StyledMenu` beside the parent). Click calls `triggered()` and closes the menu tree; click outside or Escape closes it. Open/close motion like `StyledPopup`. Registers with `PopupManager` so it closes other popups. |
| `StyledImage` | album art | Keep; corner radius from shape tokens. |
| `DisplayIndicator` (osd) | volume/brightness OSD | `surfaceContainer` card, `shape.large`, icon + `titleSmall` label + value with `%` + `StyledProgressBar`. Fade with motion tokens. |

`SymbolButton` is replaced by `IconButton` (delete or alias, builder's
call).

### 6. Widget mapping

Color-role conventions used throughout:

- Bar groups and popup cards: `surfaceContainer`; nested cards inside a
  popup: `surfaceContainerHigh`; OSD: `surfaceContainer`.
- Primary text `onSurface`; secondary text `onSurfaceVariant`.
- Active/accent: `primary`; tonal emphasis: `secondaryContainer` /
  `onSecondaryContainer`; dividers `outlineVariant`.
- Overlays (clipboard): `scrim` at `state.scrim`.
- Status: good = `green`, warning = `yellow`, bad = `error`.

| Widget | Changes |
|---|---|
| `Bar` | Groups are `BarGroup`s; height and margins unchanged. |
| `ResourceBlock` / `ResourceWidget` / Cpu/Gpu/Memory | `BarGroup`. Label `onSurfaceVariant`, value `onSurface`. Temperature text color = continuous blend `green → yellow → error` over the same 0–100 °C range CpuUsage/GpuUsage use today (they currently compute an rgba gradient; replace with theme colors). Popup card per §5. Import `qs.theme` explicitly instead of relying on `Bar.qml`'s dynamic scope. |
| `UsageDiagram` | Line `primary`, area/points `primary` with alpha, axes/grid `outlineVariant`, labels `onSurfaceVariant` in the theme font, value ticks `tertiary`; tooltip `StyledToolTip`. |
| `ClockWidget` | Single `BarGroup` (no nested `WrapperRectangle`); `labelLarge`. |
| `CalendarWidget` | Card per §5. Month title `titleMedium`; chevrons `IconButton`; weekday header `labelSmall onSurfaceVariant`; day cells circular; today = `primary` fill + `onPrimary` text; other days `onSurface`; outside-month days at `disabledContent` alpha; hover state layer. |
| `SoundWidget` / `MprisWidget` | `BarGroup`; icons via `MaterialSymbol`. Volume popup: replace the bare white `Rectangle` with a proper `Surface` containing `VolumeIndicator`. |
| `PlayerControl` | Card with album art (`shape.medium`), title `titleMedium`, artist `bodyMedium onSurfaceVariant`, position `StyledProgressBar`, previous/next as `IconButton` (play/pause too if trivial with existing Mpris API; builder's call). Fix calls to missing `MprisUtil` functions (use its existing properties). |
| `VolumeIndicator` / `BrightnessIndicator` | Through `DisplayIndicator`. |
| `System` | `BarGroup` containing Language, Battery, Network, Light, Bluetooth; LightWidget's nested pill removed. |
| `LanguageWidget` | Popup rows as `ListItem`; active layout highlighted (`secondaryContainer`), fixing today's inverted emphasis. |
| `BatteryWidget` | Popup card per §5, text roles; content unchanged. |
| `NetworkWidget` | Icon via Symbols name from `Network`; popup card; latency dots `green`/`yellow`/`error`. |
| `LightWidget` / `LightColorWheel` | `StyledSwitch` and `StyledSlider` in `primary`. The bulb's actual color is shown only where it is information: the bar status dot and the wheel's selection marker. Wheel ring `outlineVariant`; marker border `onSurface`. |
| `BluetoothWidget` | Icon via Symbols name. Its popup has no content today; don't show an empty card (hide the popup until there is content). |
| `Tray` / `TrayItem` | `BarGroup`; hover state layer per item; colorization defaults to `onSurface` (see §1). Right-click opens `StyledMenu` for the item's `menu` (when `hasMenu`); left-click behavior unchanged. |
| `ClipboardPopup` | Scrim, `Surface` (`surfaceContainer`, `shape.extraLarge`, elevation 3), `SearchField`, `ListItem` rows (selected `secondaryContainer`), pin as `push_pin` toggle `IconButton` tinted `yellow` when pinned, `Divider` for the Recent separator, `StyledScrollBar`, footer as a tonal/text button that's actually centered. |
| `ScreenOverlay` | No visual change beyond `DisplayIndicator`. |

### 7. Deletions

User-approved (never instantiated):

- `src/modules/launcher/` (`AppLauncher.qml`, `list-apps.sh`, `qmldir`)
- `src/widget/network/WifiPanel.qml`
- `src/widget/network/NetworkTooltip.qml`
- `src/widget/system/ProcessViewer.qml` (+ its `widget/qmldir` entry)
- `src/element/ClippedFilledCircularProgress.qml` (+ qmldir entry)
- `src/element/StyledRectangularShadow.qml` (+ qmldir entry)

Superseded by this design:

- `src/theme/Themes.qml`, the `Theme` type (replaced by the `Theme`
  singleton), `src/theme/Icons.qml`, `src/fonts/MaterialIcons-Regular.ttf`.
- Every `import QtQuick.Controls.Material` (only `StyledProgressBar` used it).

### 8. Bugs fixed along the way

Only ones that break what's drawn, in files being touched:

- `shell.qml`: remove the leftover 400×400 debug `MouseArea` + XHR over the
  bar's left side.
- `PlayerControl.qml`: calls `MprisUtil.getImage/getTitle/getArtist`, which
  don't exist.
- `TrayItem.qml`: right-click calls `menu.open()` on a missing id (now opens
  `StyledMenu`, see §5); the icon is drawn twice (the source `IconImage`
  isn't hidden under its `MultiEffect`).
- `SoundWidget.qml`: blank white 200×200 volume popup.
- `CalendarWidget.qml`: hardcoded white/red/black cells.
- `ClipboardPopup.qml`: footer content not centered. Also check whether
  delegate `model.index` resolves to the row number instead of the entry's
  `index` role (pin/copy on click may hit the wrong entry); fix if so.
- `LanguageWidget.qml`: active layout shown dimmer than the others.
- `DisplayIndicator.qml`: no-op `anchors.margins`; value shown without `%`.
- `widget/qmldir`: invalid lowercase `clipboard clipboard/ClipboardPopup.qml`
  entry.
- `Network.qml`: `property var hostStates: {}` is parsed as an empty block
  (undefined), which can make `NetworkWidget` throw before the first check;
  use `({})`.

### 9. Known, not fixed (out of scope)

`UsageDiagram` ignoring `minY` in its Y mapping; `ClipboardService` image
prefix off-by-one; clipboard list not live-updating while open; Hyprland
layouts empty until the first switch; `Session.qml` crashing when
`XDG_CURRENT_DESKTOP` is unset; `ProcessUsage` service left unused after
`ProcessViewer` is deleted; hardcoded English strings.

## My calls (not discussed with the user — check these)

1. Default `theme.source` is `"wallpaper"`, falling back to the seed.
2. Seed default `#c6a0f6` (today's accent); default scheme `tonal-spot`,
   mode `dark`, `--prefer saturation` for image extraction (not
   configurable).
3. One palette for all monitors, from `theme.monitor` or the first
   configured monitor.
4. Wallpaper change detection by polling `awww query` every 3s, plus an IPC
   `theme reload` hook.
5. Cached palette in `~/.cache/mtsw-bar/colors.json`; baked-in fallback
   palette.
6. 400ms cross-fade on palette changes.
7. Material Symbols **Rounded**, provided by the Nix modules (not bundled
   in the repo), loaded by file path from `MTSW_SYMBOLS_FONT` with a
   system-font fallback.
8. Bar groups stay as separate pills (`surfaceContainer`, fully rounded),
   not one continuous bar (same layout as today).
9. Light widget controls use `primary`; the bulb color only appears in the
   status dot and wheel marker.
10. Tray icons tint to `onSurface` by default.
11. Temperature color: continuous `green → yellow → error` blend.
12. Bluetooth's empty popup is hidden.
13. Component specs follow current M3 (with the 2025 Expressive slider and
    progress styles).

## Left to the builder

- Exact file/module layout for the color service and new elements.
- Internal structure of `Theme` sub-objects, property naming details beyond
  the role names above.
- Exact compact sizes inside the bar, as long as the bar stays 32px with
  ~14px text and ~18px icons.
- How Nix modules expose `MTSW_MATUGEN` and fonts (HM vs NixOS specifics).
- Whether `SymbolButton` is deleted or kept as a thin alias.
- Verification approach. There are no tests: at minimum `qmllint` on
  changed files, launching the bar and checking the log for QML
  errors/warnings in both `seed` and `wallpaper` modes and in dark and
  light, and a visual pass by the user.
