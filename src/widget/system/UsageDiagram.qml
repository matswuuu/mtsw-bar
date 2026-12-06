import QtQuick
import QtQuick.Controls
import qs.element
import qs.i18n

Item {
    id: root

    property var points: []

    property int paddingLeft: 0
    property int paddingRight: 0
    property int paddingTop: 0
    property int paddingBottom: 0

    property int minX: 0
    property int minY: 0
    property int maxX: 0
    property int maxY: 0
    property int xSteps: 0
    property int ySteps: 0
    property bool drawPoints: false

    property string title
    property int fontSize: 14
    property string fontFamily: "JetBrains Mono"

    property string pointColor: "white"
    property string lineColor: "white"
    property string valueColor: "red"
    property string axisColor: "white"
    property string textColor: "white"

    // Look & feel
    property string gridColor: ""            // empty -> derived from axisColor
    property real lineWidth: 2
    property bool smooth: true               // smooth spline vs. straight segments
    property bool fillArea: true             // gradient fill under the curve
    property real fillOpacity: 0.28
    property bool drawGrid: true             // subtle background grid
    property bool showEndMarker: true        // marker on the latest sample
    property bool showTitle: true

    // Smoothness: ease towards new data instead of snapping
    property bool animate: true
    property int animationDuration: 1000    // ms; ~match the 1s data cadence

    property var xFormatter: (x) => x
    property var yFormatter: (y) => y

    // ---- internal render state ----
    property var _toPoints: []
    property var _fromPoints: []
    property var _renderedPoints: []
    property var hoverPoint: null
    property real transitionProgress: 1

    // ---------------- data handling ----------------

    function sanitizePoints(raw) {
        const out = []
        if (!raw) return out
        for (let i = 0; i < raw.length; i++) {
            const p = raw[i]
            if (!p) continue
            const x = Number(p.x)
            const y = Number(p.y)
            if (!isFinite(x) || x < 0) continue
            if (!isFinite(y) || y < 0) {
                // hole in the series: keep length, render as a gap
                out.push({ x: x, y: null })
                continue
            }
            out.push({ x: x, y: y })
        }
        out.sort((a, b) => a.x - b.x)
        return out
    }

    // Append-only: existing rendered points are never re-animated or modified;
    // only appended (newly appearing) points are eased in.
    property int _appendedStart: 0
    property var _appendedFrom: null

    function prefixMatches(prev, next) {
        if (next.length < prev.length) return false
        for (let i = 0; i < prev.length; i++) {
            const a = prev[i]
            const b = next[i]
            if (a.x !== b.x) return false
            if (a.y === null && b.y === null) continue
            if (a.y === null || b.y === null) return false
            if (Math.abs(a.y - b.y) > 1e-6) return false
        }
        return true
    }

    function setTargets() {
        const next = sanitizePoints(points)
        const prev = _renderedPoints

        transitionAnim.stop()

        if (next.length === 0) {
            _fromPoints = []
            _toPoints = []
            _renderedPoints = []
            _appendedStart = 0
            transitionProgress = 1
            canvas.requestPaint()
            return
        }

        // append-only fast path: old prefix unchanged, only a tail was appended
        if (animate
            && animationDuration > 0
            && next.length > prev.length
            && prefixMatches(prev, next)) {
            _appendedStart = prev.length
            _appendedFrom = (_appendedStart > 0
                && prev[_appendedStart - 1].y !== null)
                ? prev[_appendedStart - 1].y : null
            _fromPoints = prev
            _toPoints = next
            transitionProgress = 0
            transitionAnim.start()
            return
        }

        // nothing appended or not append-only: render instantly; NEVER re-animate old
        _fromPoints = next
        _toPoints = next
        _renderedPoints = next
        _appendedStart = next.length
        _appendedFrom = null
        transitionProgress = 1
        canvas.requestPaint()
    }

    function recomputeRendered() {
        const t = transitionProgress
        const n = _toPoints.length
        const appendedStart = _appendedStart
        const out = []

        for (let i = 0; i < n; i++) {
            const b = _toPoints[i]

            // old points: rendered instantly, unchanged
            if (i < appendedStart) {
                out.push({ x: b.x, y: b.y })
                continue
            }

            // appended-new points: ease in; old points are never touched
            let y = b.y
            if (_appendedFrom !== null && b.y !== null) {
                y = _appendedFrom + (b.y - _appendedFrom) * t
            }
            out.push({ x: b.x, y: y })
        }

        _renderedPoints = out
        canvas.requestPaint()
    }

    NumberAnimation {
        id: transitionAnim
        target: root
        property: "transitionProgress"
        from: 0
        to: 1
        duration: root.animationDuration
        easing.type: Easing.InOutCubic
    }

    onPointsChanged: setTargets()
    onTransitionProgressChanged: recomputeRendered()

    onMinXChanged: canvas.requestPaint()
    onMinYChanged: canvas.requestPaint()
    onMaxXChanged: canvas.requestPaint()
    onMaxYChanged: canvas.requestPaint()
    onXStepsChanged: canvas.requestPaint()
    onYStepsChanged: canvas.requestPaint()

    onPaddingLeftChanged: canvas.requestPaint()
    onPaddingRightChanged: canvas.requestPaint()
    onPaddingTopChanged: canvas.requestPaint()
    onPaddingBottomChanged: canvas.requestPaint()

    onPointColorChanged: canvas.requestPaint()
    onLineColorChanged: canvas.requestPaint()
    onValueColorChanged: canvas.requestPaint()
    onAxisColorChanged: canvas.requestPaint()
    onTextColorChanged: canvas.requestPaint()
    onGridColorChanged: canvas.requestPaint()

    onLineWidthChanged: canvas.requestPaint()
    onSmoothChanged: canvas.requestPaint()
    onFillAreaChanged: canvas.requestPaint()
    onFillOpacityChanged: canvas.requestPaint()
    onDrawGridChanged: canvas.requestPaint()
    onDrawPointsChanged: canvas.requestPaint()
    onShowEndMarkerChanged: canvas.requestPaint()
    onFontSizeChanged: canvas.requestPaint()
    onFontFamilyChanged: canvas.requestPaint()

    Component.onCompleted: setTargets()

    // ---------------- small helpers ----------------

    function rgbaString(colorString, alpha) {
        const c = Qt.color(colorString)
        const r = Math.round(c.r * 255)
        const g = Math.round(c.g * 255)
        const b = Math.round(c.b * 255)
        return "rgba(" + r + "," + g + "," + b + "," + alpha + ")"
    }

    // Fritsch-Carlson monotone tangents for a run of mapped points
    function monotoneTangents(pts) {
        const n = pts.length
        const m = new Array(n).fill(0)
        if (n < 2) return m

        const slope = new Array(n - 1)
        for (let i = 0; i < n - 1; i++) {
            const dx = pts[i + 1].px - pts[i].px
            slope[i] = dx === 0 ? 0 : (pts[i + 1].py - pts[i].py) / dx
        }

        m[0] = slope[0]
        m[n - 1] = slope[n - 2]

        for (let i = 1; i < n - 1; i++) {
            if (slope[i - 1] * slope[i] <= 0) m[i] = 0
            else m[i] = (slope[i - 1] + slope[i]) / 2
        }

        for (let i = 0; i < n - 1; i++) {
            if (slope[i] === 0) {
                m[i] = 0
                m[i + 1] = 0
                continue
            }
            const a = m[i] / slope[i]
            const b = m[i + 1] / slope[i]
            const s = a * a + b * b
            if (s > 9) {
                const t = 3 / Math.sqrt(s)
                m[i] = t * a * slope[i]
                m[i + 1] = t * b * slope[i]
            }
        }

        return m
    }

    function buildSplinePath(ctx, run, smooth) {
        if (!run.length) return
        ctx.moveTo(run[0].px, run[0].py)

        if (!smooth || run.length < 3) {
            for (let i = 1; i < run.length; i++) {
                ctx.lineTo(run[i].px, run[i].py)
            }
            return
        }

        const m = monotoneTangents(run)
        const n = run.length
        for (let i = 0; i < n - 1; i++) {
            const p0 = run[i]
            const p1 = run[i + 1]
            const dx = p1.px - p0.px
            ctx.bezierCurveTo(
                p0.px + dx / 3, p0.py + m[i] * dx / 3,
                p1.px - dx / 3, p1.py - m[i + 1] * dx / 3,
                p1.px, p1.py
            )
        }
    }

    // ---------------- UI ----------------

    // Render current canvas contents to an image file (e.g. for debugging).
    function saveImage(path) {
        return canvas.save(path)
    }


    StyledText {
        id: titleLabel
        text: root.title
        z: 1
        visible: root.showTitle && root.title.length > 0
        anchors {
            right: parent.right
            top: parent.top
        }
    }

    Canvas {
        id: canvas
        anchors.fill: parent

        antialiasing: true
        renderTarget: Canvas.FramebufferObject
        renderStrategy: Canvas.Cooperative

        // ---- coordinate mapping (shared with hover) ----
        function getScaleX() {
            return (width - root.paddingLeft - root.paddingRight) / ((root.maxX - root.minX) || 1)
        }

        function getScaleY() {
            return (height - root.paddingTop - root.paddingBottom) / ((root.maxY - root.minY) || 1)
        }

        function mapX(x) {
            return root.paddingLeft + (x - root.minX) * getScaleX()
        }

        function mapY(y) {
            return height - root.paddingBottom - (y - root.minY) * getScaleY()
        }

        onPaint: {
            const ctx = getContext("2d")
            const w = width
            const h = height
            ctx.clearRect(0, 0, w, h)

            const pL = root.paddingLeft
            const pR = root.paddingRight
            const pT = root.paddingTop
            const pB = root.paddingBottom

            const left = pL
            const right = w - pR
            const top = pT
            const bottom = h - pB
            const plotW = Math.max(1, right - left)
            const plotH = Math.max(1, bottom - top)

            const minX = root.minX
            const minY = root.minY
            const maxX = root.maxX
            const maxY = root.maxY
            const spanX = (maxX - minX) || 1
            const spanY = (maxY - minY) || 1

            const fontPx = root.fontSize
            ctx.font = fontPx + "px " + root.fontFamily
            const tickSize = Math.max(4, fontPx * 0.4)

            const lineColor = root.lineColor
            const gridStyle = root.gridColor.length > 0
                ? root.gridColor
                : root.rgbaString(root.axisColor, 0.12)
            const axisStyle = root.rgbaString(root.axisColor, 0.55)

            const xSteps = root.xSteps > 0 ? root.xSteps : 1
            const ySteps = root.ySteps > 0 ? root.ySteps : 1

            // ---- split rendered points into contiguous valid runs ----
            const pts = root._renderedPoints
            const runs = []
            let cur = []
            for (let i = 0; i < pts.length; i++) {
                const p = pts[i]
                if (p.y === null || !isFinite(p.y)) {
                    if (cur.length) { runs.push(cur); cur = [] }
                    continue
                }
                let py = mapY(p.y)
                if (py < top) py = top
                else if (py > bottom) py = bottom
                cur.push({ px: mapX(p.x), py: py, x: p.x, y: p.y })
            }
            if (cur.length) runs.push(cur)

            // ---- background grid ----
            if (root.drawGrid) {
                ctx.save()
                ctx.strokeStyle = gridStyle
                ctx.lineWidth = 1

                for (let i = 1; i < xSteps; i++) {
                    const value = minX + spanX * (i / xSteps)
                    const x = mapX(value)
                    ctx.beginPath()
                    ctx.moveTo(x, top)
                    ctx.lineTo(x, bottom)
                    ctx.stroke()
                }

                for (let i = 1; i < ySteps; i++) {
                    const value = minY + spanY * (i / ySteps)
                    const y = mapY(value)
                    ctx.beginPath()
                    ctx.moveTo(left, y)
                    ctx.lineTo(right, y)
                    ctx.stroke()
                }

                ctx.restore()
            }

            // clip data rendering to the plot area
            ctx.save()
            ctx.beginPath()
            ctx.rect(left, top, plotW, plotH)
            ctx.clip()

            // ---- area fill ----
            if (root.fillArea && runs.length > 0) {
                const grad = ctx.createLinearGradient(0, top, 0, bottom)
                grad.addColorStop(0, root.rgbaString(lineColor, root.fillOpacity))
                grad.addColorStop(1, root.rgbaString(lineColor, 0.0))
                ctx.fillStyle = grad

                for (let r = 0; r < runs.length; r++) {
                    const run = runs[r]
                    if (run.length < 2) continue
                    ctx.beginPath()
                    root.buildSplinePath(ctx, run, root.smooth)
                    ctx.lineTo(run[run.length - 1].px, bottom)
                    ctx.lineTo(run[0].px, bottom)
                    ctx.closePath()
                    ctx.fill()
                }
            }

            // ---- line ----
            ctx.strokeStyle = lineColor
            ctx.lineWidth = root.lineWidth
            ctx.lineJoin = "round"
            ctx.lineCap = "round"

            for (let r = 0; r < runs.length; r++) {
                const run = runs[r]
                ctx.beginPath()
                root.buildSplinePath(ctx, run, root.smooth)
                ctx.stroke()
            }

            // ---- individual points ----
            if (root.drawPoints) {
                ctx.fillStyle = root.pointColor
                for (let r = 0; r < runs.length; r++) {
                    for (let i = 0; i < runs[r].length; i++) {
                        ctx.beginPath()
                        ctx.arc(runs[r][i].px, runs[r][i].py, fontPx * 0.2, 0, Math.PI * 2)
                        ctx.fill()
                    }
                }
            }

            // ---- marker on the latest sample ----
            if (root.showEndMarker && runs.length > 0) {
                const lastRun = runs[runs.length - 1]
                const last = lastRun[lastRun.length - 1]
                ctx.beginPath()
                ctx.arc(last.px, last.py, root.lineWidth + 2.5, 0, Math.PI * 2)
                ctx.strokeStyle = root.rgbaString(lineColor, 0.45)
                ctx.lineWidth = 1.5
                ctx.stroke()
                ctx.beginPath()
                ctx.arc(last.px, last.py, root.lineWidth + 0.5, 0, Math.PI * 2)
                ctx.fillStyle = lineColor
                ctx.fill()
            }

            ctx.restore()

            // ---- axes ----
            ctx.strokeStyle = axisStyle
            ctx.lineWidth = 1
            ctx.beginPath()
            ctx.moveTo(left, top)
            ctx.lineTo(left, bottom)
            ctx.lineTo(right, bottom)
            ctx.stroke()

            // ---- labels ----
            ctx.fillStyle = root.textColor
            ctx.strokeStyle = root.valueColor
            ctx.lineWidth = 1

            // X axis labels
            ctx.textAlign = "center"
            ctx.textBaseline = "top"

            for (let i = 0; i <= xSteps; i++) {
                const value = minX + spanX * (i / xSteps)
                const x = mapX(value)

                ctx.fillText(
                    root.xFormatter(value.toFixed(0)),
                    x,
                    bottom + tickSize + 2
                )

                ctx.beginPath()
                ctx.moveTo(x, bottom)
                ctx.lineTo(x, bottom + tickSize)
                ctx.stroke()
            }

            // Y axis labels
            ctx.textAlign = "right"
            ctx.textBaseline = "middle"

            for (let i = 0; i <= ySteps; i++) {
                const value = minY + spanY * (i / ySteps)
                const y = mapY(value)

                ctx.fillText(
                    root.yFormatter(value.toFixed(0)),
                    left - tickSize - 3,
                    y
                )

                ctx.beginPath()
                ctx.moveTo(left - tickSize, y)
                ctx.lineTo(left, y)
                ctx.stroke()
            }

            // ---- hover crosshair + marker ----
            if (root.hoverPoint) {
                const hp = root.hoverPoint
                ctx.save()
                ctx.strokeStyle = root.rgbaString(root.lineColor, 0.35)
                ctx.lineWidth = 1
                ctx.setLineDash([3, 3])
                ctx.beginPath()
                ctx.moveTo(hp.px, top)
                ctx.lineTo(hp.px, bottom)
                ctx.stroke()
                ctx.restore()

                ctx.beginPath()
                ctx.arc(hp.px, hp.py, root.lineWidth + 1.5, 0, Math.PI * 2)
                ctx.fillStyle = root.lineColor
                ctx.fill()
                ctx.lineWidth = 1.5
                ctx.strokeStyle = root.rgbaString(root.lineColor, 0.6)
                ctx.stroke()
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true

            onPositionChanged: (mouse) => {
                let closestPoint = null
                let minDist = 14 * 14

                for (const pt of root._renderedPoints) {
                    if (pt.y === null || !isFinite(pt.y)) continue

                    const px = canvas.mapX(pt.x)
                    const py = canvas.mapY(pt.y)
                    const dx = mouse.x - px
                    const dy = mouse.y - py
                    const dist = dx * dx + dy * dy

                    if (dist < minDist) {
                        minDist = dist
                        closestPoint = { px: px, py: py, x: pt.x, y: pt.y }
                    }
                }

                if (closestPoint) {
                    root.hoverPoint = closestPoint

                    chartToolTip.text = I18n.t(
                        "chart.tooltip",
                        root.xFormatter(closestPoint.x),
                        root.yFormatter(closestPoint.y)
                    )
                    chartToolTip.x = Math.min(mouse.x + 10, canvas.width - 10)
                    chartToolTip.y = mouse.y - 40
                    chartToolTip.visible = true
                } else {
                    root.hoverPoint = null
                    chartToolTip.visible = false
                }

                canvas.requestPaint()
            }

            onExited: {
                root.hoverPoint = null
                chartToolTip.visible = false
                canvas.requestPaint()
            }
        }

        ToolTip {
            id: chartToolTip
            delay: 0
            timeout: -1
            background: Rectangle {
                color: "#222"
                border.color: root.lineColor
                radius: 4
            }
            contentItem: StyledText {
                text: chartToolTip.text
                color: root.textColor
                font.pixelSize: 12
            }
        }
    }
}
