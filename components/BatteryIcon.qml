import QtQuick
import qs

Item {
    id: root

    property real size: Theme.px(12)
    property int level: 0
    property bool pluggedIn: false
    property bool charging: false
    property color color: Theme.text
    property color fillColor: !charging && level <= 10 ? Theme.critical : color

    readonly property real bodyWidth: Math.round(size * 1.75)
    readonly property real terminalWidth: Math.max(1.8, size / 6)

    implicitWidth: bodyWidth + 1 + terminalWidth
    implicitHeight: size + 2

    onSizeChanged: drawing.requestPaint()
    onLevelChanged: drawing.requestPaint()
    onPluggedInChanged: drawing.requestPaint()
    onChargingChanged: drawing.requestPaint()
    onColorChanged: drawing.requestPaint()
    onFillColorChanged: drawing.requestPaint()

    Canvas {
        id: drawing
        anchors.fill: parent

        readonly property color chargingColor: Theme.batteryChargingColor
        readonly property color boltOnFill: Theme.batteryBoltOnFill

        onChargingColorChanged: requestPaint()
        onBoltOnFillChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        function traceBolt(ctx, left, top, boltWidth, boltHeight) {
            ctx.beginPath();
            ctx.moveTo(left + boltWidth, top + boltHeight * 0.28);
            ctx.lineTo(left + boltWidth * 0.43, top + boltHeight * 0.92);
            ctx.lineTo(left + boltWidth * 0.43, top + boltHeight * 0.59);
            ctx.lineTo(left, top + boltHeight * 0.72);
            ctx.lineTo(left + boltWidth * 0.57, top + boltHeight * 0.08);
            ctx.lineTo(left + boltWidth * 0.57, top + boltHeight * 0.41);
            ctx.closePath();
        }

        onPaint: {
            const ctx = getContext("2d");
            const bodyY = (height - root.size) / 2;
            const border = Math.max(1.25, root.size / 12);
            const halfBorder = border / 2;
            const corner = root.size / 5;
            const fraction = Math.max(0, Math.min(100, root.level)) / 100;
            const fillEnd = fraction > 0 ? border + fraction * (root.bodyWidth - 2 * border) : 0;

            ctx.clearRect(0, 0, width, height);
            ctx.beginPath();
            ctx.roundedRect(halfBorder, bodyY + halfBorder, root.bodyWidth - border, root.size - border, corner, corner);

            // The body path clips the level at the rounded corners.
            if (fraction > 0) {
                ctx.save();
                ctx.clip();
                ctx.fillStyle = root.fillColor;
                ctx.fillRect(0, bodyY, fillEnd, root.size);
                ctx.restore();
            }

            ctx.lineWidth = border;
            ctx.strokeStyle = root.color;
            ctx.stroke();

            ctx.beginPath();
            ctx.roundedRect(root.bodyWidth + 1, (height - root.size / 3) / 2, root.terminalWidth, root.size / 3, 1, 1);
            ctx.fillStyle = root.color;
            ctx.fill();

            if (root.pluggedIn) {
                const boltWidth = root.size * 0.96;
                const boltHeight = root.size * 0.65;
                const left = (root.bodyWidth - boltWidth) / 2;
                const top = (height - boltHeight) / 2;
                ctx.lineJoin = "round";
                ctx.lineWidth = Math.max(1, root.size / 14);

                // Use opposite strokes on either side of the fill edge.
                for (const filled of [true, false]) {
                    ctx.save();
                    ctx.beginPath();
                    ctx.rect(filled ? 0 : fillEnd, 0, filled ? fillEnd : root.bodyWidth - fillEnd, height);
                    ctx.clip();
                    traceBolt(ctx, left, top, boltWidth, boltHeight);
                    ctx.strokeStyle = filled ? boltOnFill : root.color;
                    ctx.stroke();
                    ctx.restore();
                }

                if (root.charging) {
                    traceBolt(ctx, left, top, boltWidth, boltHeight);
                    ctx.fillStyle = chargingColor;
                    ctx.fill();
                }
            }
        }
    }
}
