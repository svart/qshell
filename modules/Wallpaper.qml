// Wallpaper on every screen (background layer, cropped to fill, like
// swaybg -m fill), loaded at screen size. With Features.wallpaperBackdrop
// also a blurred, dimmed copy that niri places in the overview backdrop.
pragma ComponentBehavior: Bound
import QtQuick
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

            Image {
                anchors.fill: parent
                source: screenScope.source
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

                BlurredWallpaper {
                    anchors.fill: parent
                    source: screenScope.source
                }
            }
        }
    }
}
