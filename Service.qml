import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower
import qs.Commons

// Runs bin/refresh-rate-memory when the power source changes, when the display
// panel saves a choice, and when the built-in display returns. No polling.
Item {
  id: root
  visible: false

  property var shell: null

  readonly property string tool: decodeURIComponent(String(Qt.resolvedUrl("bin/refresh-rate-memory")).replace(/^file:\/\//, ""))
  readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"
  readonly property string panelChoices: panelFile.text
  property bool applyPending: false
  property bool rememberPending: false

  onPanelChoicesChanged: {
    rememberPending = true
    Qt.callLater(root.runNext)
  }

  function apply() {
    applyPending = true
    Qt.callLater(root.runNext)
  }

  function runNext() {
    if (toolProcess.running) return
    var action = applyPending ? "apply" : rememberPending ? "remember" : ""
    if (action === "") return
    if (action === "apply") applyPending = false
    else rememberPending = false
    toolProcess.command = ["timeout", "10", root.tool, action]
    toolProcess.running = true
  }

  WatchedFile {
    id: panelFile
    path: root.stateHome + "/omarchy/monitors/settings"
  }

  Process {
    id: toolProcess
    stderr: StdioCollector { id: toolErrors; waitForEnd: true }
    onExited: function(code) {
      if (code !== 0) console.warn("Refresh Rate Memory: exit", code, toolErrors.text.trim().slice(0, 200))
      // Deferred: the process still reports running while it signals exit.
      Qt.callLater(root.runNext)
    }
  }

  Connections {
    target: UPower
    function onOnBatteryChanged() { root.apply() }
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name === "monitoradded" && /^(eDP|LVDS|DSI)-/.test(event.data)) returnTimer.restart()
    }
  }

  // Omarchy restores its saved mode first when a display returns.
  Timer {
    id: returnTimer
    interval: 1500
    onTriggered: root.apply()
  }

  Component.onCompleted: apply()
}
