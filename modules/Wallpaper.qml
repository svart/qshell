// Wallpaper on every screen (background layer, cropped to fill, like
// swaybg -m fill), loaded at screen size. With Features.wallpaperBackdrop
// also a blurred, dimmed copy that niri places in the overview backdrop.
// A press on either closes an open menu or dropdown: both are our own
// surfaces, so the compositor does not (see Menus.qml).
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs
import qs.components
import qs.services as Services

Variants {
    model: Quickshell.screens

    Scope {
        id: screenScope

        required property var modelData
        readonly property string source: Services.Wallpaper.path !== "" ? "file://" + Services.Wallpaper.path : ""

        PanelWindow {
            screen: screenScope.modelData
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "qshell-wallpaper"
            color: "black"

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: Menus.close()
            }

            Loader {
                anchors.fill: parent
                active: Services.Solar.active
                sourceComponent: EarthWallpaper {}
            }

            Image {
                visible: !Services.Solar.active
                anchors.fill: parent
                source: visible ? screenScope.source : ""
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: screenScope.modelData.width * screenScope.modelData.devicePixelRatio
                sourceSize.height: screenScope.modelData.height * screenScope.modelData.devicePixelRatio
                asynchronous: true
                retainWhileLoading: true
                cache: false
            }
        }

        LazyLoader {
            active: Features.wallpaperBackdrop

            PanelWindow {
                screen: screenScope.modelData
                anchors {
                    top: true
                    bottom: true
                    left: true
                    right: true
                }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Background
                WlrLayershell.namespace: "qshell-backdrop"
                color: "black"

                Loader {
                    anchors.fill: parent
                    active: Services.Solar.active
                    sourceComponent: EarthWallpaper {
                        showDetails: false
                        layer.enabled: true
                        layer.textureSize: Qt.size(Math.max(1, width / 4), Math.max(1, height / 4))
                        layer.effect: MultiEffect {
                            blurEnabled: true
                            blur: Theme.wallpaperBackdropBlur
                            blurMax: 64
                            brightness: -Theme.wallpaperBackdropDim
                            autoPaddingEnabled: false
                        }
                    }
                }

                BlurredWallpaper {
                    visible: !Services.Solar.active
                    anchors.fill: parent
                    source: visible ? screenScope.source : ""
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                    onPressed: Menus.close()
                }
            }
        }
    }
}
