// The wallpaper cropped to fill, blurred and dimmed: niri's overview
// backdrop and the lock screen. Loaded at a quarter of the size: it is
// blurred anyway.
import QtQuick
import QtQuick.Effects
import qs

Item {
    id: root

    // A file:// URL; "" shows only black.
    property string source: ""
    property real blur: Theme.wallpaperBackdropBlur
    property real dim: Theme.wallpaperBackdropDim

    Image {
        id: small
        anchors.fill: parent
        visible: false
        source: root.source
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: Math.max(1, root.width / 4)
        sourceSize.height: Math.max(1, root.height / 4)
        asynchronous: true
        retainWhileLoading: true
        cache: false
    }

    MultiEffect {
        anchors.fill: parent
        source: small
        blurEnabled: true
        blur: root.blur
        blurMax: 64
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: root.dim
    }
}
