import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material
import Quickshell
import Quickshell.Widgets
import qs.widget
import qs.element
import qs.utils

WrapperRectangle {
    property string tempSymbol: "°C"
    property string usageSymbol: "%"

    id: resourcesLayout
    color: theme.backgroundColor
    radius: theme.borderRadius
    margin: theme.margin

    function getUsagePoints(stepX: int, maxX: int, history) {
        const points = []
        const src = history ? history : []
        for (let i = 0; i < src.length; i++) {
            const v = Number(src[i])
            points.push({x: i, y: isFinite(v) ? v : -1})
        }

        return points
    }

    RowLayout {
        spacing: 8

        CpuWidget {

        }

        GpuWidget {

        }

        MemoryWidget {

        }
    }
}
