// Keyboard and mouse: the keyboard layout and repeat, the touchpad, the
// mouse and pointer focus, and the way to the shortcuts' own page (the keys
// Hyprland uses, changed by pressing your own). Everything here is an
// AequalynSettings key rendered into input.kdl by aequalyn-niri-apply.
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/settings"
import ".."

CcPage {
    id: page
    title: "Keyboard and mouse"
    sub: "The keyboard layout and options, the touchpad, the mouse and pointer focus. The keys themselves are on their own page."

    CcSection {
        title: "Keyboard layout"
        CcChoice {
            setting: "kbLayout"
            options: [
                { key: "us", label: "English (US)" }, { key: "gb", label: "English (UK)" },
                { key: "ro", label: "Romanian" }, { key: "de", label: "German" }, { key: "fr", label: "French" },
                { key: "es", label: "Spanish" }, { key: "pt", label: "Portuguese" }, { key: "pl", label: "Polish" },
                { key: "se", label: "Swedish" }, { key: "no", label: "Norwegian" },
                { key: "dk", label: "Danish" }, { key: "fi", label: "Finnish" }
            ]
        }
        CcRow {
            title: "Layout options"
            sub: "xkb options, for example compose:ralt or ctrl:nocaps."
            CcField {
                Layout.fillWidth: true; placeholder: "compose:ralt,ctrl:nocaps"
                text: AequalynSettings.kbOptions
                onAccepted: AequalynSettings.apply("kbOptions", text)
            }
        }
        CcToggle {
            setting: "numlock"
            title: "Num Lock at startup"
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Text {
                Layout.preferredWidth: 180
                text: "Remember the layout"
                color: Cc.theme.textPrimary
                font.family: Cc.sans
                font.pixelSize: 12
                elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
            }
            CcChoice {
                Layout.fillWidth: true
                setting: "kbTrackLayout"
                options: [
                    { key: "", label: "Global (default)" },
                    { key: "global", label: "Everywhere" },
                    { key: "window", label: "Per window" }
                ]
            }
        }
    }

    CcSection {
        title: "Key repeat"
        CcSlider { setting: "keyboardRepeatDelay"; title: "Delay before repeating"; from: 0; to: 1000; step: 50; unit: " ms"; zeroText: "Default" }
        CcSlider { setting: "keyboardRepeatRate"; title: "Repeat rate"; from: 0; to: 60; step: 1; unit: "/s"; zeroText: "Default" }
    }

    CcSection {
        title: "Touchpad"
        CcToggle {
            setting: "naturalScroll"
            title: "Natural scrolling on the touchpad"
            sub: "The page moves the way your fingers do, like on a phone."
        }
        CcToggle {
            setting: "tapToClick"
            title: "Tap to click on the touchpad"
            sub: "Tap with one finger to click, with two fingers to right-click."
        }
        CcToggle {
            setting: "clickfingerBehavior"
            title: "Two-finger click on the touchpad"
            sub: "Press with two fingers anywhere for a right-click, three for a middle-click."
        }
        CcToggle {
            setting: "touchpadDwt"
            title: "Disable while typing"
            sub: "The touchpad stops answering while the keyboard is in use."
        }
        CcToggle {
            setting: "touchpadDisabledExternal"
            title: "Off with an external mouse"
            sub: "Ignore the touchpad while another mouse or touchpad is plugged in."
        }
        CcToggle {
            setting: "touchpadDrag"
            title: "Tap and drag"
            sub: "Tap, hold and move to drag a window or select text."
        }
        CcToggle {
            setting: "touchpadDwtp"
            title: "Disable while a trackpoint is used"
            sub: "The touchpad stops answering while the trackpoint moves."
        }
        CcToggle {
            setting: "touchpadDragLock"
            title: "Keep dragging after lifting a finger"
            sub: "A tap-and-drag continues even if your finger briefly leaves the pad."
        }
        CcToggle {
            setting: "touchpadLeftHanded"
            title: "Left-handed touchpad"
            sub: "Swap the touchpad's left and right ends."
        }
        CcToggle {
            setting: "touchpadMiddleEmulation"
            title: "Middle-click with both buttons"
            sub: "Pressing the left and right ends together clicks the middle button."
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Text {
                Layout.preferredWidth: 180
                text: "Acceleration profile"
                color: Cc.theme.textPrimary
                font.family: Cc.sans
                font.pixelSize: 12
                elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
            }
            CcChoice {
                Layout.fillWidth: true
                setting: "touchpadAccelProfile"
                options: [
                    { key: "", label: "Adaptive (default)" },
                    { key: "adaptive", label: "Adaptive" },
                    { key: "flat", label: "Flat" }
                ]
            }
        }
        CcSlider { setting: "touchpadAccelSpeed"; title: "Acceleration speed"; from: -1; to: 1; step: 0.1; decimals: 1 }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Text {
                Layout.preferredWidth: 180
                text: "Scroll method"
                color: Cc.theme.textPrimary
                font.family: Cc.sans
                font.pixelSize: 12
                elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
            }
            CcChoice {
                Layout.fillWidth: true
                setting: "touchpadScrollMethod"
                options: [
                    { key: "", label: "Two fingers (default)" },
                    { key: "two-finger", label: "Two fingers" },
                    { key: "edge", label: "Edge" },
                    { key: "on-button-down", label: "Button" }
                ]
            }
        }
        CcSlider { setting: "touchpadScrollFactor"; title: "Scroll speed"; from: 0.25; to: 3; step: 0.25; decimals: 2; unit: "×" }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Text {
                Layout.preferredWidth: 180
                text: "Tap buttons"
                color: Cc.theme.textPrimary
                font.family: Cc.sans
                font.pixelSize: 12
                elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
            }
            CcChoice {
                Layout.fillWidth: true
                setting: "touchpadTapButtonMap"
                options: [
                    { key: "", label: "Default (left, right, middle)" },
                    { key: "left-right-middle", label: "Left, right, middle" },
                    { key: "left-middle-right", label: "Left, middle, right" }
                ]
            }
        }
    }

    CcSection {
        title: "Mouse"
        CcToggle {
            setting: "mouseNaturalScroll"
            title: "Natural scrolling on the mouse"
            sub: "The page moves the way your fingers do, like on a phone."
        }
        CcToggle {
            setting: "mouseScrollButtonLock"
            title: "Hold the scroll button"
            sub: "With button scrolling, one press starts it and another stops it, instead of holding the button down."
        }
        CcToggle {
            setting: "mouseLeftHanded"
            title: "Left-handed mouse"
            sub: "Swap the mouse's left and right buttons."
        }
        CcToggle {
            setting: "mouseMiddleEmulation"
            title: "Middle-click with both buttons"
            sub: "Pressing the left and right buttons together clicks the middle button."
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Text {
                Layout.preferredWidth: 180
                text: "Acceleration profile"
                color: Cc.theme.textPrimary
                font.family: Cc.sans
                font.pixelSize: 12
                elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
            }
            CcChoice {
                Layout.fillWidth: true
                setting: "mouseAccelProfile"
                options: [
                    { key: "", label: "Adaptive (default)" },
                    { key: "adaptive", label: "Adaptive" },
                    { key: "flat", label: "Flat" }
                ]
            }
        }
        CcSlider { setting: "mouseAccelSpeed"; title: "Acceleration speed"; from: -1; to: 1; step: 0.1; decimals: 1 }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Text {
                Layout.preferredWidth: 180
                text: "Scroll method"
                color: Cc.theme.textPrimary
                font.family: Cc.sans
                font.pixelSize: 12
                elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
            }
            CcChoice {
                Layout.fillWidth: true
                setting: "mouseScrollMethod"
                options: [
                    { key: "", label: "Default" },
                    { key: "two-finger", label: "Two fingers" },
                    { key: "edge", label: "Edge" },
                    { key: "on-button-down", label: "Button" },
                    { key: "no-scroll", label: "No scrolling" }
                ]
            }
        }
    }

    CcSection {
        title: "Pointer focus"
        CcToggle {
            setting: "warpMouseToFocus"
            title: "Move the pointer to a focused window"
            sub: "The pointer follows keyboard focus into the newly focused window."
        }
        CcToggle {
            setting: "focusFollowsMouse"
            title: "Focus follows the pointer"
            sub: "Windows gain focus as the pointer moves over them."
        }
    }

    CcSection {
        title: "Workspaces"
        CcToggle {
            setting: "workspaceAutoBackAndForth"
            title: "Press a workspace key twice to go back"
            sub: "Choosing the workspace you are already on returns to the previous one."
        }
        CcToggle {
            setting: "overviewHotCorner"
            title: "Overview from the top-left corner"
            sub: "Moving the pointer to the very corner opens and closes the overview."
        }
    }
}
