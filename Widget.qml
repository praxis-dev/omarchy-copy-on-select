import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// The bar icon of copy-on-select. It runs bin/copy-on-select while the feature
// is on, opens a panel with the on/off switch on a click, and shows a short
// message under the icon each time a selection was copied.
Panel {
  id: root
  moduleName: "praxis-dev.copy-on-select"
  ipcTarget: "praxis-dev.copy-on-select"
  manageIpc: false

  // The switch answers at once; `chosen` holds the new value until the
  // settings file has caught up with it.
  readonly property bool saved: root.setting("enabled", true) !== false
  property var chosen: null
  readonly property bool active: chosen !== null ? chosen : saved
  onSavedChanged: chosen = null

  readonly property bool showMessage: root.setting("showMessage", true) !== false
  readonly property bool emptySelection: root.setting("emptySelection", false) === true
  readonly property string script: decodeURIComponent(
    String(Qt.resolvedUrl("bin/copy-on-select")).replace(/^file:\/\//, ""))
  readonly property var command: emptySelection ? [script, "--watch", "--clear"] : [script, "--watch"]

  // The message: how many characters the last copy held, and whether it shows.
  property int copiedCount: 0
  property bool messageShown: false
  // How long the message stays.
  property int messageMs: 1200

  readonly property color foreground: bar ? bar.foreground : Commons.Color.foreground
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function setActive(on) {
    if (on === active) return
    chosen = on
    save.command = ["omarchy", "bar", "set", root.moduleName, "enabled", on ? "true" : "false", "--json"]
    save.running = true
  }

  // Starts or stops the watcher to match the switch and the settings. A
  // watcher running with old settings is stopped here and started again when
  // it has exited.
  function apply() {
    restart.stop()
    if (watcher.running) {
      if (!active || JSON.stringify(watcher.command) !== JSON.stringify(command)) watcher.running = false
    } else if (active) {
      watcher.command = command
      watcher.running = true
    }
  }

  // Takes one line of the watcher's output: "copied <characters>".
  function report(line) {
    var match = /^copied (\d{1,9})$/.exec(String(line || "").trim())
    if (!match || !showMessage || root.opened) return
    copiedCount = parseInt(match[1], 10)
    messageShown = true
    hideMessage.restart()
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Component.onCompleted: apply()
  onActiveChanged: {
    if (!active) messageShown = false
    apply()
  }
  onCommandChanged: apply()
  onOpenedChanged: if (opened) {
    messageShown = false
    Qt.callLater(function() { if (panel.loadedContent) panel.loadedContent.forceActiveFocus() })
  }

  Process {
    id: watcher
    stdout: SplitParser {
      onRead: function(line) { root.report(line) }
    }
    // Stopped on purpose, or gone by itself: either way start it again if
    // the feature is on, after a pause so a failing start does not spin.
    onExited: if (root.active) restart.restart()
  }

  Timer {
    id: restart
    interval: 2000
    onTriggered: root.apply()
  }

  Process { id: save }

  Timer {
    id: hideMessage
    interval: root.messageMs
    onTriggered: root.messageShown = false
  }

  ShellIpc {
    target: root.ipcTarget
    function open(): void { root.open() }
    function close(): void { root.close() }
    function toggle(): void { root.toggle() }
    function on(): string { root.setActive(true); return "on" }
    function off(): string { root.setActive(false); return "off" }
    function flip(): string { root.setActive(!root.active); return root.active ? "on" : "off" }
    function state(): string {
      return JSON.stringify({ on: root.active, watching: watcher.running, message: root.messageShown, copied: root.copiedCount })
    }
    // Shows the message as a copy of that many characters would.
    function message(count: int): string { root.report("copied " + count); return root.messageShown ? "shown" : "hidden" }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰆏"
    dimmed: !root.active
    onPressed: function(buttonCode) {
      if (buttonCode === Qt.RightButton) root.setActive(!root.active)
      else root.toggle()
    }
  }

  // The message. A window of its own beside the icon: it is not one of the
  // bar's panels, so it closes none of them, takes no focus and lets clicks
  // through.
  PopupWindow {
    id: message
    readonly property int margin: Math.max(Style.gapsOut, Style.space(4))
    readonly property string edge: root.bar && root.bar.position ? root.bar.position : "top"

    visible: root.messageShown
    color: "transparent"
    mask: Region {}
    implicitWidth: card.borderLeft + Style.spacing.controlPaddingX * 2 + label.implicitWidth + card.borderRight
    implicitHeight: card.borderTop + Style.spacing.popupRowHeight + card.borderBottom

    anchor {
      id: place
      window: button.QsWindow.window
      adjustment: PopupAdjustment.Slide
      edges: Edges.Top | Edges.Left
      gravity: Edges.Bottom | Edges.Right
      rect.width: 1
      rect.height: 1

      onAnchoring: {
        var window = button.QsWindow.window
        if (!window) return
        var w = message.implicitWidth
        var h = message.implicitHeight
        var x = button.width / 2 - w / 2
        var y = button.height + message.margin
        if (message.edge === "bottom") {
          y = -h - message.margin
        } else if (message.edge === "left") {
          x = button.width + message.margin
          y = button.height / 2 - h / 2
        } else if (message.edge === "right") {
          x = -w - message.margin
          y = button.height / 2 - h / 2
        }
        var point = window.contentItem.mapFromItem(button, x, y)
        if (message.edge === "top" || message.edge === "bottom") {
          point.x = Math.max(message.margin, Math.min(point.x, window.width - w - message.margin))
        } else {
          point.y = Math.max(message.margin, Math.min(point.y, window.height - h - message.margin))
        }
        place.rect.x = Math.round(point.x)
        place.rect.y = Math.round(point.y)
      }
    }

    BorderSurface {
      id: card
      anchors.fill: parent
      color: Commons.Color.popups.background
      borderSpec: Border.withWidth(
        Border.surfaceSpec("popups", "border", Commons.Color.popups.border, 1), 1)
      radius: Style.cornerRadius

      Text {
        textFormat: Text.PlainText
        id: label
        anchors.centerIn: parent
        text: strings.tn("copied", root.copiedCount).arg(Commons.I18n.formatNumber(root.copiedCount))
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(340))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight, Style.space(320))

    content: PanelKeyCatcher {
      implicitHeight: column.implicitHeight
      anchors.fill: parent
      onActivateRequested: root.setActive(!root.active)
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: column
        width: parent.width
        spacing: Style.space(12)

        Item {
          id: header
          width: parent.width
          implicitHeight: hero.implicitHeight
          // The hero's trailingControl resolves `root` to PanelHero, so it
          // reaches the widget through this item.
          readonly property bool on: root.active
          readonly property string hint: root.active ? strings.t("turnOff") : strings.t("turnOn")
          function flip() { root.setActive(!root.active) }

          PanelHero {
            id: hero
            width: parent.width
            title: strings.t("title")
            meta: root.active ? strings.t("state.on") : strings.t("state.off")
            foreground: root.foreground
            fontFamily: root.fontFamily
            iconOpacity: root.active ? 1.0 : 0.5
            iconComponent: Component {
              Text {
                textFormat: Text.PlainText
                text: "󰆏"
                color: hero.foreground
                font.family: hero.fontFamily
                font.pixelSize: Style.font.display
              }
            }

            trailingControl: Component {
              ToggleSwitch {
                id: power
                checked: header.on
                hasCursor: true
                foreground: hero.foreground
                onToggled: header.flip()

                PanelToolTip {
                  visible: power.containsMouse
                  text: header.hint
                  fontFamily: hero.fontFamily
                }
              }
            }
          }
        }

        Text {
          textFormat: Text.PlainText
          width: parent.width
          text: strings.t("about")
          color: Qt.darker(root.foreground, 1.55)
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          wrapMode: Text.WordWrap
        }
      }
    }
  }
}
