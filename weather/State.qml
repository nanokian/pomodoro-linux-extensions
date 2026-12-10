pragma Singleton
import QtQuick
import QtCore as Core
import Quickshell
import Quickshell.Io
Singleton {
  id: root
  Core.Settings {
    id: settings
    location: Core.StandardPaths.writableLocation(Core.StandardPaths.ConfigLocation) + "/pond-interface/weather.ini"
    property bool shown: true
  }
  readonly property bool shown: settings.shown
  property var data: null
  property string error: ""
  property string updated: ""
  readonly property bool busy: fetch.running
  function setShown(value) { settings.shown = value; settings.sync(); }
  function refresh() { if (shown && !fetch.running) fetch.running = true; }
  function description(code, day) {
    if (code === 0) return day ? "Sunny" : "Clear night";
    if (code === 1) return day ? "Mostly sunny" : "Mostly clear";
    if (code === 2) return "Partly cloudy";
    if (code === 3) return "Cloudy";
    if (code <= 48) return "Foggy";
    if (code <= 57) return "Drizzle";
    if (code <= 67) return "Rainy";
    if (code <= 77) return "Snowy";
    if (code <= 82) return "Heavy rain";
    if (code <= 86) return "Snowing";
    return "Thunderstorms";
  }
  Timer { interval: 900000; repeat: true; running: root.shown; triggeredOnStart: true; onTriggered: root.refresh() }
  Process {
    id: fetch
    command: ["python3", Quickshell.shellDir + "/weather/fetch.py"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const result = JSON.parse(text);
          if (result.error) { root.error = result.error; return; }
          root.data = result;
          root.error = "";
          root.updated = Qt.formatDateTime(new Date(), "HH:mm");
        } catch(e) { root.error = "Weather unavailable · tap to retry"; }
      }
    }
  }
}
