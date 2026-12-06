import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material
import Quickshell
import Quickshell.Widgets
import qs.widget
import qs.element
import qs.utils

StyledPopup {
    id: root

    property string title
    property string usageText
    property string tempText
    property string tempColor
    property var diagrams: []

    property int chartWidth: 400
    property int chartHeight: 250

    // Append-only series with stable x: existing points are never shifted
    // or rewritten; only new samples are appended at the end.
    function getUsagePoints(stepX: int, maxX: int, history) {
        const points = []
        const src = history ? history : []
        for (let i = 0; i < src.length; i++) {
            const v = Number(src[i])
            points.push({x: i, y: isFinite(v) ? v : -1})
        }

        return points
    }

    contentItem: WrapperRectangle {
        color: theme.backgroundColor2
        radius: theme.borderRadius
        margin: theme.margin + 4

        ColumnLayout {
            Repeater {
                id: chartRepeater

                // integer model: delegates persist across data updates so the
                // chart can animate smoothly instead of being recreated
                model: root.diagrams.length

                delegate: UsageDiagram {
                    id: diagramItem
                    required property int index

                    // Avoid per-frame JS + Canvas redraws for hidden popups.
                    animate: false

                    readonly property var diagramData:
                        root.diagrams[index] ? root.diagrams[index] : ({})

                    width: root.chartWidth
                    height: root.chartHeight

                    paddingLeft: 60
                    paddingRight: 20
                    paddingTop: 10
                    paddingBottom: 40

                    xSteps: 6
                    ySteps: 5

                    lineColor: "#4aa3ff"
                    valueColor: "red"
                    axisColor: "white"

                    points: root.getUsagePoints(
                        diagramData.stepX ? diagramData.stepX : 1,
                        diagramData.maxX ? diagramData.maxX : 0,
                        diagramData.history
                    )

                    minX: diagramData.minX ? diagramData.minX : 0
                    minY: diagramData.minY ? diagramData.minY : 0
                    maxX: diagramData.maxX ? diagramData.maxX : 0
                    maxY: diagramData.maxY ? diagramData.maxY : 0

                    title: diagramData.title ? diagramData.title : ""

                    xFormatter: diagramData.xFormatter ? diagramData.xFormatter : ((x) => x)
                    yFormatter: diagramData.yFormatter ? diagramData.yFormatter : ((y) => y)
                }
            }
        }
    }

    RowLayout {
        spacing: 4

        StyledText {
            text: root.title
        }
        StyledText {
            text: root.usageText
        }
        StyledText {
            text: root.tempText
            color: root.tempColor
        }
    }
}
