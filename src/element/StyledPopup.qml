import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.utils
import qs.theme
import qs.manager

WrapperMouseArea {
    readonly property Theme theme: Themes.active
    required property var contentItem
    property int hoverCountTrigger: 300

    property bool triggerHovered
    property bool popupHovered
    property int triggerHoverCount

    id: root
    hoverEnabled: true

    onEntered: {
        triggerHovered = true;
        triggerHoverCount = 0;
    }
    onExited: {
        triggerHovered = false;
        hide();
    }

    function show() {
        PopupManager.registerPopup(root)
        fadeAnim.stop();
        appearAnim.start();
        window.visible = true;
    }

    function hide() {
        if (triggerHovered || popupHovered) return;
        appearAnim.stop();
        fadeAnim.restart();
    }

    function forceHide() {
        appearAnim.stop();
        window.visible = false
    }

    // Prevent accidental movements without a 100 Hz hover polling loop.
    Timer {
        id: hoverTimer
        interval: hoverCountTrigger
        running: triggerHovered && triggerHoverCount < hoverCountTrigger
        repeat: false
        onTriggered: {
            triggerHoverCount = hoverCountTrigger;
            show();
        }
    }

    PopupWindow {
        id: window
        color: "transparent"
        implicitWidth: wrapper.width
        implicitHeight: wrapper.height
        visible: false
        anchor {
            item: root
            rect {
                x: (root.width - width) / 2
                y: root.implicitHeight + 10
            }
        }

        MouseArea {
            id: wrapper
            implicitWidth: contentItem.width
            implicitHeight: contentItem.height
            hoverEnabled: true

            onEntered: {
                popupHovered = true;
                show();
            }
            onExited: {
                popupHovered = false;
                hide();
            }

            SequentialAnimation on opacity {
                id: appearAnim
                PropertyAnimation {
                    to: 1; duration: 200
                }
            }

            SequentialAnimation on opacity {
                id: fadeAnim
                PropertyAnimation {
                    to: 1; duration: 200
                }
                PauseAnimation {
                    duration: 400
                }
                PropertyAnimation {
                    to: 0; duration: 200
                }
                onFinished: {
                    window.visible = false
                }
            }

            Component.onCompleted: {
                contentItem.parent = wrapper
                contentItem.anchors.centerIn = wrapper
            }
        }
    }
}
