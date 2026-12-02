import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Widgets
import Quickshell.Io
import qs.element
import qs.utils
import qs.theme
import qs.widget
import qs.config

PanelWindow {
    id: root
    color: "transparent"
    anchors {
        top: true
        left: true
        right: true
    }
    margins {
        left: 10
        right: 10
        top: 6
    }
    implicitHeight: 32

    readonly property var theme: Themes.active

    // -----------------------------------------------------------------
    // Configurable widgets
    //
    // Widget placement is read from the existing config file
    // (~/.config/mtsw-bar/config.json):
    //
    //   {
    //     "bar": {
    //       "widgets": {
    //         "left":   ["resource"],
    //         "center": ["clock"],
    //         "right":  ["sound", "system", "tray"]
    //       }
    //     }
    //   }
    //
    // Each section is an ordered list of widget names; unknown names are
    // ignored. `left`, `center` and `right` map to the three bar layouts.
    // Omitting `bar.widgets` keeps the default layout shown above; when
    // `bar.widgets` is set, sections that are not listed are left empty.
    // -----------------------------------------------------------------

    readonly property var defaultWidgets: ({
        "left": ["resource"],
        "center": ["clock"],
        "right": ["sound", "system", "tray"]
    })

    // canonical widget name -> component
    readonly property var widgetComponents: ({
        "resource": resourceBlockComponent,
        "clock": clockComponent,
        "sound": soundComponent,
        "system": systemComponent,
        "tray": trayComponent,
        "battery": batteryComponent,
        "bluetooth": bluetoothComponent,
        "calendar": calendarComponent,
        "language": languageComponent,
        "light": lightComponent,
        "network": networkComponent,
        "mpris": mprisComponent,
        "cpu": cpuComponent,
        "gpu": gpuComponent,
        "memory": memoryComponent,
        "weather": weatherComponent
    })

    // accepted (normalized) spellings -> canonical widget name
    readonly property var widgetAliases: ({
        "resource": "resource",
        "resourceblock": "resource",
        "clock": "clock",
        "clockwidget": "clock",
        "sound": "sound",
        "soundwidget": "sound",
        "system": "system",
        "tray": "tray",
        "battery": "battery",
        "batterywidget": "battery",
        "bluetooth": "bluetooth",
        "bluetoothwidget": "bluetooth",
        "calendar": "calendar",
        "calendarwidget": "calendar",
        "language": "language",
        "languagewidget": "language",
        "light": "light",
        "lightwidget": "light",
        "network": "network",
        "networkwidget": "network",
        "mpris": "mpris",
        "mpriswidget": "mpris",
        "cpu": "cpu",
        "cpuwidget": "cpu",
        "gpu": "gpu",
        "gpuwidget": "gpu",
        "memory": "memory",
        "memorywidget": "memory",
        "weather": "weather",
        "weatherwidget": "weather"
    })

    function canonicalWidgetName(name) {
        if (typeof name !== "string") return null;

        const key = name.toLowerCase().replace(/[\s_\-]/g, "");
        if (key === "") return null;

        return root.widgetAliases.hasOwnProperty(key) ? root.widgetAliases[key] : null;
    }

    function widgetComponentFor(canonicalName) {
        return root.widgetComponents.hasOwnProperty(canonicalName) ? root.widgetComponents[canonicalName] : null;
    }

    function widgetNamesFor(section) {
        const barConfig = (Config.config && Config.config.bar && typeof Config.config.bar === "object")
            ? Config.config.bar : {};
        const widgetsConfig = (barConfig.widgets !== null && typeof barConfig.widgets === "object" && !Array.isArray(barConfig.widgets))
            ? barConfig.widgets : null;

        let list;
        if (widgetsConfig === null) {
            // bar.widgets is not configured at all: keep the default layout
            list = root.defaultWidgets[section] || [];
        } else {
            // explicitly configured layout: sections that are not listed are empty
            list = widgetsConfig[section];
            if (list === undefined || list === null) list = [];
        }

        if (typeof list === "string") list = [list];

        if (!Array.isArray(list)) {
            console.warn("Bar: invalid widget list for section '" + section + "', ignoring");
            return [];
        }

        const names = [];
        for (let i = 0; i < list.length; i++) {
            const canonical = canonicalWidgetName(list[i]);
            if (canonical === null) {
                console.warn("Bar: unknown widget " + JSON.stringify(list[i]) + " in section '" + section + "', ignoring");
                continue;
            }
            names.push(canonical);
        }
        return names;
    }

    RowLayout {
        id: leftLayout
        anchors {
            left: parent.left
            verticalCenter: parent.verticalCenter
        }

        Repeater {
            model: root.widgetNamesFor("left")

            delegate: Loader {
                required property var modelData
                sourceComponent: root.widgetComponentFor(modelData)
            }
        }
    }

    RowLayout {
        id: centerLayout
        anchors {
            centerIn: parent
        }

        Repeater {
            model: root.widgetNamesFor("center")

            delegate: Loader {
                required property var modelData
                sourceComponent: root.widgetComponentFor(modelData)
            }
        }
    }

    RowLayout {
        id: rightLayout
        anchors {
            right: parent.right
            verticalCenter: parent.verticalCenter
        }

        Repeater {
            model: root.widgetNamesFor("right")

            delegate: Loader {
                required property var modelData
                sourceComponent: root.widgetComponentFor(modelData)
            }
        }
    }

    Component {
        id: resourceBlockComponent
        ResourceBlock {}
    }

    Component {
        id: clockComponent
        ClockWidget {}
    }

    Component {
        id: soundComponent
        SoundWidget {}
    }

    Component {
        id: systemComponent
        System {}
    }

    Component {
        id: trayComponent
        Tray {}
    }

    Component {
        id: batteryComponent
        BatteryWidget {}
    }

    Component {
        id: bluetoothComponent
        BluetoothWidget {}
    }

    Component {
        id: calendarComponent
        CalendarWidget {}
    }

    Component {
        id: languageComponent
        LanguageWidget {}
    }

    Component {
        id: lightComponent
        LightWidget {}
    }

    Component {
        id: networkComponent
        NetworkWidget {}
    }

    Component {
        id: mprisComponent
        MprisWidget {}
    }

    Component {
        id: cpuComponent
        CpuWidget {}
    }

    Component {
        id: gpuComponent
        GpuWidget {}
    }

    Component {
        id: memoryComponent
        MemoryWidget {}
    }

    Component {
        id: weatherComponent
        WeatherWidget {}
    }
}
