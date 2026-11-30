pragma Singleton
// Clock/time formatting singleton used by the bar.
// Formats current time/date according to AequalynSettings (24h/seconds) so
// consumers can bind to `timeString`/`dateString` directly.

import Quickshell
import QtQuick
import "root:/settings"

// Singleton providing formatted clock strings for the bar.
// Reads user preferences from AequalynSettings (24h/seconds) and updates via
// SystemClock. Exposed as properties so Bar/other consumers can bind directly.
Singleton {
  id: root

  // Guard against the settings singleton not being initialised yet on the
  // very first evaluation (avoids "Unable to assign [undefined] to QString").
  readonly property string timeString: {
    if (!clock.date) return ""
    const use24 = AequalynSettings.use24h === undefined ? true : AequalynSettings.use24h
    const secs = AequalynSettings.clockSeconds === undefined ? false : AequalynSettings.clockSeconds
    const fmt = use24
      ? (secs ? "HH:mm:ss" : "HH:mm")
      : (secs ? "h:mm:ss ap" : "h:mm ap")
    Qt.formatDateTime(clock.date, fmt)
  }

  readonly property string dateString: {
    if (!clock.date) return ""
    Qt.formatDateTime(clock.date, AequalynSettings.clockDateFormat || "ddd MMM d")
  }

  // Ticks every second; format strings above decide what is shown.
  SystemClock {
    id: clock
    precision: SystemClock.Seconds
  }
}
