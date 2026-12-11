pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import "../lib/monitors.js" as LayoutLib

Rectangle {
    id: canvas

    required property var displays
    required property var overlapping
    required property int selectedDisplay
    required property list<string> barOutputs
    signal displaySelected(index: int)
    signal displayMoved(index: int, x: int, y: int)

    property var dragPreview: null
    // The preview moves only the dragged tile. The frame follows the draft on release.
    readonly property var bounds: LayoutLib.layoutBounds(displays)
    readonly property real ratio: Math.min(Math.max(1, width - Theme.px(54)) / bounds.width, Math.max(1, height - Theme.px(54)) / bounds.height)
    readonly property real originX: (width - bounds.width * ratio) / 2 - bounds.x * ratio
    readonly property real originY: (height - bounds.height * ratio) / 2 - bounds.y * ratio

    function movePreview(index: int, x: real, y: real): void {
        const display = displays[index];
        const others = displays.filter((_, otherIndex) => otherIndex !== index);
        const tolerance = Theme.px(8) / ratio;
        const horizontal = LayoutLib.snap(x, display.width, others, "x", "width", tolerance);
        const vertical = LayoutLib.snap(y, display.height, others, "y", "height", tolerance);
        dragPreview = {
            index: index,
            x: horizontal.position,
            y: vertical.position,
            xGuide: horizontal.guide,
            yGuide: vertical.guide
        };
    }

    clip: true
    color: Theme.groupFill
    radius: Theme.px(12)
    border.color: Theme.groupBorder

    Canvas {
        anchors.fill: parent
        anchors.margins: Theme.px(10)
        readonly property color gridColor: Theme.divider
        readonly property real gridSpacing: Theme.px(16)

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onGridColorChanged: requestPaint()
        onGridSpacingChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.fillStyle = gridColor;
            for (let x = gridSpacing / 2; x < width; x += gridSpacing) {
                for (let y = gridSpacing / 2; y < height; y += gridSpacing)
                    ctx.fillRect(x, y, 1, 1);
            }
        }
    }

    Canvas {
        id: guides

        anchors.fill: parent
        z: 2
        visible: canvas.dragPreview !== null
        readonly property real guideX: canvas.dragPreview?.xGuide ?? NaN
        readonly property real guideY: canvas.dragPreview?.yGuide ?? NaN
        readonly property color guideColor: Theme.accent

        onGuideXChanged: requestPaint()
        onGuideYChanged: requestPaint()
        onGuideColorChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onVisibleChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.strokeStyle = guideColor;
            ctx.lineWidth = Theme.px(2);
            ctx.setLineDash([Theme.px(6), Theme.px(4)]);
            ctx.beginPath();
            if (Number.isFinite(guideX)) {
                const x = canvas.originX + guideX * canvas.ratio;
                ctx.moveTo(x, 0);
                ctx.lineTo(x, height);
            }
            if (Number.isFinite(guideY)) {
                const y = canvas.originY + guideY * canvas.ratio;
                ctx.moveTo(0, y);
                ctx.lineTo(width, y);
            }
            ctx.stroke();
        }
    }

    UiText {
        anchors.centerIn: parent
        visible: canvas.displays.length === 0
        text: "No connected displays"
        font.pixelSize: Theme.settingsTextSize
        color: Theme.textSecondary
    }

    Repeater {
        model: canvas.displays.length

        delegate: Rectangle {
            id: tile

            required property int index
            readonly property var geometry: canvas.displays[index]
            readonly property bool overlaps: canvas.overlapping[index]
            readonly property bool chosen: canvas.selectedDisplay === index
            readonly property bool offline: !geometry.enabled || !geometry.connected
            readonly property bool hasBar: !offline && canvas.barOutputs.includes(geometry.connector)
            readonly property bool moving: canvas.dragPreview?.index === index

            x: canvas.originX + (moving ? canvas.dragPreview.x : geometry.x) * canvas.ratio
            y: canvas.originY + (moving ? canvas.dragPreview.y : geometry.y) * canvas.ratio
            width: geometry.width * canvas.ratio
            height: geometry.height * canvas.ratio
            z: moving || chosen ? 1 : 0
            clip: true
            color: Theme.settingsBackground
            border.color: overlaps ? Theme.critical : chosen ? Theme.accent : Theme.settingsPickerBorder
            border.width: chosen ? Theme.px(2) : 1
            radius: Theme.px(8)
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: geometry.label
            Accessible.description: hasBar ? "QShell bar shown" : ""
            Accessible.onPressAction: tile.select()

            function select(): void {
                canvas.displaySelected(index);
                forceActiveFocus();
            }

            Rectangle {
                anchors.fill: parent
                anchors.margins: tile.border.width
                color: tile.chosen && !tile.offline ? Theme.accentSoft : pointer.containsMouse ? Theme.hover : "transparent"
                radius: Theme.px(6)
            }

            Rectangle {
                anchors.top: parent.top
                anchors.topMargin: Theme.settingsMonitorBarInset
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.max(0, tile.width - 2 * Theme.settingsMonitorBarInset)
                height: Math.min(Theme.settingsMonitorBarHeight, tile.height / 8)
                radius: height / 2
                color: Theme.accent
                visible: tile.hasBar && width > 0 && tile.height > 2 * Theme.settingsMonitorBarInset
            }

            ColumnLayout {
                anchors.centerIn: parent
                width: Math.max(0, tile.width - Theme.px(14))
                spacing: Theme.px(3)

                UiText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: Theme.settingsTextSize
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    text: tile.geometry.label
                }

                UiText {
                    Layout.fillWidth: true
                    visible: tile.height > Theme.px(50)
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: Theme.settingsSmallSize
                    color: Theme.textSecondary
                    elide: Text.ElideRight
                    text: !tile.geometry.connected ? "Disconnected" : !tile.geometry.enabled ? "Off" : tile.geometry.width + " × " + tile.geometry.height
                }
            }

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Space) {
                    tile.select();
                    event.accepted = true;
                    return;
                }
                const step = event.modifiers & Qt.ShiftModifier ? 10 : 1;
                const x = event.key === Qt.Key_Left ? -step : event.key === Qt.Key_Right ? step : 0;
                const y = event.key === Qt.Key_Up ? -step : event.key === Qt.Key_Down ? step : 0;
                if (x === 0 && y === 0)
                    return;
                canvas.displaySelected(tile.index);
                canvas.displayMoved(tile.index, tile.geometry.x + x, tile.geometry.y + y);
                event.accepted = true;
            }

            MouseArea {
                id: pointer

                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                cursorShape: tile.moving ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                property point pressPoint
                property point startPosition

                onPressed: mouse => {
                    tile.select();
                    pressPoint = mapToItem(canvas, mouse.x, mouse.y);
                    startPosition = Qt.point(tile.geometry.x, tile.geometry.y);
                }

                onPositionChanged: mouse => {
                    if (!pressed)
                        return;
                    const point = mapToItem(canvas, mouse.x, mouse.y);
                    const dx = point.x - pressPoint.x;
                    const dy = point.y - pressPoint.y;
                    if (!tile.moving && Math.hypot(dx, dy) < Theme.px(4))
                        return;
                    canvas.movePreview(tile.index, startPosition.x + dx / canvas.ratio, startPosition.y + dy / canvas.ratio);
                }

                onReleased: {
                    if (!tile.moving)
                        return;
                    const preview = canvas.dragPreview;
                    canvas.dragPreview = null;
                    if (preview.x !== startPosition.x || preview.y !== startPosition.y)
                        canvas.displayMoved(tile.index, preview.x, preview.y);
                }

                onCanceled: canvas.dragPreview = null
            }
        }
    }
}
