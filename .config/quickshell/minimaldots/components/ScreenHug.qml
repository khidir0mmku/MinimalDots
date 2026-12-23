import QtQuick
import ".."

// Bingkai tipis dekoratif yang menyatu dengan bar (tanpa mengurangi area window / click-through)
Item {
    id: root

    property string barPosition: Theme.barPosition
    property int barThickness: Theme.barThickness
    property bool floating: Theme.floating
    property int frameThickness: Theme.hugThickness
    property int cornerRadius: Theme.hugRadius
    property color fillColor: Theme.barBgColor

    onBarPositionChanged: hugCanvas.requestPaint()
    onBarThicknessChanged: hugCanvas.requestPaint()
    onFloatingChanged: hugCanvas.requestPaint()
    onFrameThicknessChanged: hugCanvas.requestPaint()
    onCornerRadiusChanged: hugCanvas.requestPaint()
    onFillColorChanged: hugCanvas.requestPaint()
    onWidthChanged: hugCanvas.requestPaint()
    onHeightChanged: hugCanvas.requestPaint()

    Canvas {
        id: hugCanvas
        anchors.fill: parent

        onPaint: {
            if (width <= 0 || height <= 0) return;

            const ctx = getContext("2d");
            const c = root.fillColor;
            const t = root.frameThickness;
            const b = root.barThickness;
            const pos = root.barPosition;
            const isFloating = root.floating;

            // Area luar bingkai (mengecualikan strip bar saat menempel agar warna tidak dobel)
            const outerLeft = (!isFloating && pos === "left") ? b : 0;
            const outerTop = (!isFloating && pos === "top") ? b : 0;
            const outerRight = (!isFloating && pos === "right") ? (width - b) : width;
            const outerBottom = (!isFloating && pos === "bottom") ? (height - b) : height;

            // Area dalam yang dilubangi (membentuk frame tipis + 4 sudut cekung)
            const inLeft = (!isFloating && pos === "left") ? b : t;
            const inTop = (!isFloating && pos === "top") ? b : t;
            const inRight = (!isFloating && pos === "right") ? (width - b) : (width - t);
            const inBottom = (!isFloating && pos === "bottom") ? (height - b) : (height - t);

            const iw = Math.max(0, inRight - inLeft);
            const ih = Math.max(0, inBottom - inTop);
            const r = Math.min(root.cornerRadius, iw / 2, ih / 2);

            ctx.clearRect(0, 0, width, height);

            // 1. Gambar bidang frame luar
            ctx.globalCompositeOperation = "source-over";
            ctx.fillStyle = Qt.rgba(c.r, c.g, c.b, c.a);
            ctx.fillRect(outerLeft, outerTop, outerRight - outerLeft, outerBottom - outerTop);

            // 2. Lubangi bagian tengah dengan sudut membulat (menghasilkan 4 sudut cekung mulus)
            ctx.globalCompositeOperation = "destination-out";
            ctx.fillStyle = "rgba(0, 0, 0, 1)";
            ctx.beginPath();
            ctx.moveTo(inLeft + r, inTop);
            ctx.lineTo(inRight - r, inTop);
            ctx.quadraticCurveTo(inRight, inTop, inRight, inTop + r);
            ctx.lineTo(inRight, inBottom - r);
            ctx.quadraticCurveTo(inRight, inBottom, inRight - r, inBottom);
            ctx.lineTo(inLeft + r, inBottom);
            ctx.quadraticCurveTo(inLeft, inBottom, inLeft, inBottom - r);
            ctx.lineTo(inLeft, inTop + r);
            ctx.quadraticCurveTo(inLeft, inTop, inLeft + r, inTop);
            ctx.closePath();
            ctx.fill();

            ctx.globalCompositeOperation = "source-over";
        }
    }
}
