pragma Singleton
import QtQuick
import QtCore as Core
import Quickshell
import ".." as Shell
import "Distraction.js" as Distraction

Singleton {
  id: root
  Core.Settings {
    id: saved
    location: Core.StandardPaths.writableLocation(Core.StandardPaths.ConfigLocation) + "/pond-interface/pomodoro.ini"
    property bool shown: true
    property bool onBreak: false
    property int focusMinutes: 25
    property int breakMinutes: 5
    property int pausedSeconds: 1500
    property double focusStartEvent: 0
    property string studyDate: ""
    property string subjectReminderDate: ""
    property string dailyHistoryJson: "{}"
    property bool socialMediaBlocking: true
    property bool distractionTracking: true
    property bool distractionPaused: false
    property double distractionRemainingMs: 0
    property double distractedMilliseconds: 0
    property double totalMilliseconds: 0
    property double startedAt: 0
    property double deadline: 0
    property string subjectsJson: '["Discrete Math","Geo","Chem","Phys","Calc"]'
    property string subjectColorsJson: "{}"
    property string selectedSubject: "Discrete Math"
    property string subjectMillisecondsJson: "{}"
    property double subjectStartedAt: 0
  }
  property bool waving: false
  property bool departing: false
  readonly property bool companionVisible: shown && (running || waving)
  function endFarewell() {
    farewellWait.stop();
    farewellExit.stop();
    waving = false;
    departing = false;
  }
  function sayGoodbye() {
    if (!shown) return;
    waving = true;
    farewellWait.restart();
  }
  Timer {
    id: farewellWait
    interval: 2500
    onTriggered: {
      root.departing = true;
      farewellExit.restart();
    }
  }
  Timer { id: farewellExit; interval: 1100; onTriggered: root.endFarewell() }
  onShownChanged: if (!shown) endFarewell()
  readonly property bool socialMediaBlocking: saved.socialMediaBlocking
  function setSocialMediaBlocking(enabled) { saved.socialMediaBlocking = enabled; saved.sync(); }
  readonly property bool distractionPaused: saved.distractionPaused
  readonly property bool windowInfoReady: Shell.NiriMsg.windowSnapshotReady
  onWindowInfoReadyChanged: Qt.callLater(tick)
  readonly property bool distractionTracking: saved.distractionTracking
  readonly property string activeDistractionSite: {
    const focused = Object.values(Shell.NiriMsg._windows).find(window => window.isFocused);
    return Distraction.siteForWindow(focused);
  }
  property string distractedSite: ""
  property double distractionCheckpoint: 0
  property double lastDistractionNotice: 0
  property double lastDistractionSync: 0
  readonly property string distractedTime: formatStudyTime(saved.distractedMilliseconds)
  onActiveDistractionSiteChanged: Qt.callLater(tick)
  onRunningChanged: {
    if (running && waving) endFarewell();
    Qt.callLater(tick);
  }
  onDistractionTrackingChanged: Qt.callLater(tick)

  function recordDistraction(until) {
    if (distractionCheckpoint > 0 && distractedSite && windowInfoReady && running && !saved.onBreak) {
      saved.distractedMilliseconds += Math.max(0, (saved.distractionPaused ? until : Math.min(until, saved.deadline)) - distractionCheckpoint);
    }
    distractionCheckpoint = Math.max(distractionCheckpoint, until);
  }
  function updateDistraction() {
    // Preserve an automatic pause until the compositor restores its window list.
    if (!windowInfoReady && saved.distractionTracking && shown && running && !saved.onBreak) return;
    const site = saved.distractionTracking && shown && running && !saved.onBreak
        && (saved.distractionPaused || now < saved.deadline) ? activeDistractionSite : "";
    if (site && !saved.distractionPaused) {
      recordElapsed();
      saved.distractionRemainingMs = Math.max(0, saved.deadline - now);
      saved.distractionPaused = true;
      saved.deadline = 0;
      saved.sync();
    } else if (!site && saved.distractionPaused) {
      saved.deadline = now + saved.distractionRemainingMs;
      saved.distractionPaused = false;
      saved.distractionRemainingMs = 0;
      saved.startedAt = now;
      beginSubjectElapsed();
      saved.sync();
    }
    if (site !== distractedSite) {
      distractedSite = site;
      if (site && (lastDistractionNotice === 0 || now - lastDistractionNotice >= 60000)) {
        lastDistractionNotice = now;
        Quickshell.execDetached(["notify-send", "--app-name=Pomodoro", "--expire-time=7000",
          "Social media distraction", "ur being distracted, put ur ass together bro"]);
      }
      saved.sync();
      lastDistractionSync = now;
    } else if (site && now - lastDistractionSync >= 10000) {
      saved.sync();
      lastDistractionSync = now;
    }
  }
  function setDistractionTracking(enabled) {
    tick();
    saved.distractionTracking = enabled;
    updateDistraction();
    saved.sync();
  }
  readonly property var subjects: {
    try {
      const entries = JSON.parse(saved.subjectsJson);
      return Array.isArray(entries) ? entries.filter(s => typeof s === "string" && s.trim().length > 0) : [];
    } catch (e) { return []; }
  }
  readonly property string selectedSubject: subjects.includes(saved.selectedSubject) ? saved.selectedSubject : ""
  readonly property var subjectMilliseconds: {
    try {
      const totals = JSON.parse(saved.subjectMillisecondsJson);
      return totals && typeof totals === "object" && !Array.isArray(totals) ? totals : {};
    } catch (e) { return {}; }
  }
  function subjectSeconds(name) {
    const stored = Object.prototype.hasOwnProperty.call(subjectMilliseconds, name)
      ? Number(subjectMilliseconds[name]) : 0;
    const elapsed = running && !saved.distractionPaused && !saved.onBreak && selectedSubject === name && saved.subjectStartedAt > 0
      ? Math.max(0, Math.min(now, saved.deadline) - saved.subjectStartedAt) : 0;
    return Math.floor(((Number.isFinite(stored) ? Math.max(0, stored) : 0) + elapsed) / 1000);
  }
  function subjectTime(name) {
    const seconds = subjectSeconds(name);
    return Math.floor(seconds / 3600) + ":" + String(Math.floor(seconds / 60) % 60).padStart(2, "0")
      + ":" + String(seconds % 60).padStart(2, "0");
  }
  function recordSubjectElapsed(until = now) {
    if (running && !saved.distractionPaused && !saved.onBreak && selectedSubject && saved.subjectStartedAt > 0) {
      const stored = Object.prototype.hasOwnProperty.call(subjectMilliseconds, selectedSubject)
        ? Number(subjectMilliseconds[selectedSubject]) : 0;
      const elapsed = Math.max(0, Math.min(until, saved.deadline) - saved.subjectStartedAt);
      const totals = JSON.parse(JSON.stringify(subjectMilliseconds));
      Object.defineProperty(totals, selectedSubject, {
        value: (Number.isFinite(stored) ? Math.max(0, stored) : 0) + elapsed,
        enumerable: true, configurable: true, writable: true
      });
      saved.subjectMillisecondsJson = JSON.stringify(totals);
    }
    saved.subjectStartedAt = 0;
  }
  function beginSubjectElapsed() {
    saved.subjectStartedAt = running && !saved.distractionPaused && !saved.onBreak && selectedSubject ? now : 0;
  }
  readonly property var defaultSubjectColors: ({
    "discrete math": "#b59aff", "geo": "#78c99a", "chem": "#f2bd6b",
    "phys": "#77b9f5", "calc": "#ef8fae"
  })
  readonly property var subjectPalette: [
    "#54ddd2", "#ff795e", "#d8df6a", "#db82ed", "#6595ff",
    "#b5e886", "#ff9bce", "#e29c68", "#66d6f1", "#e66c91",
    "#8e89dd", "#43ae87", "#e8d49a", "#cf719f", "#a4bdd2",
    "#bcab70", "#a5e5c4", "#f5a492", "#95a8ff", "#c5a1d2"
  ]
  readonly property var subjectColors: {
    try {
      const colors = JSON.parse(saved.subjectColorsJson);
      return colors && typeof colors === "object" && !Array.isArray(colors) ? colors : {};
    } catch (e) { return {}; }
  }
  function subjectColor(name) {
    const key = name.trim().toLowerCase();
    if (!key) return Shell.Theme.colors.selection;
    if (Object.prototype.hasOwnProperty.call(defaultSubjectColors, key)) return defaultSubjectColors[key];
    if (Object.prototype.hasOwnProperty.call(subjectColors, key)) return subjectColors[key];
    return subjectPalette[0];
  }
  function ensureSubjectColors() {
    const colors = Object.assign({}, subjectColors);
    // Reserve the original subjects' colors, including subjects added again later.
    const used = Object.values(defaultSubjectColors).concat(Object.values(colors));
    let changed = false;
    for (const name of subjects) {
      const key = name.trim().toLowerCase();
      if (Object.prototype.hasOwnProperty.call(defaultSubjectColors, key)
          || Object.prototype.hasOwnProperty.call(colors, key)) continue;
      const candidates = subjectPalette.slice();
      // Extra shades keep new subjects distinct after the curated palette fills up.
      for (let i = 0; i < 360; i++)
        candidates.push(Qt.hsla(i / 360, 0.60 + (i % 3) * 0.1, 0.62 + (i % 4) * 0.04, 1).toString());
      let best = candidates[0];
      let bestDistance = -1;
      for (const candidate of candidates) {
        if (used.includes(candidate)) continue;
        const rgb = parseInt(candidate.slice(1), 16);
        let distance = Infinity;
        for (const other of used) {
          const value = parseInt(other.slice(1), 16);
          const dr = (rgb >> 16 & 255) - (value >> 16 & 255);
          const dg = (rgb >> 8 & 255) - (value >> 8 & 255);
          const db = (rgb & 255) - (value & 255);
          distance = Math.min(distance, dr * dr + dg * dg + db * db);
        }
        if (distance > bestDistance) { bestDistance = distance; best = candidate; }
        // Prefer a curated shade when it is clearly separated from existing colors.
        if (subjectPalette.includes(candidate) && distance >= 6400) break;
      }
      Object.defineProperty(colors, key, { value: best, enumerable: true, configurable: true, writable: true });
      used.push(best);
      changed = true;
    }
    if (changed) { saved.subjectColorsJson = JSON.stringify(colors); saved.sync(); }
  }
  function addSubject(value) {
    const name = value.trim().replace(/\s+/g, " ").slice(0, 40);
    if (!name) return false;
    tick();
    recordSubjectElapsed();
    const existing = subjects.find(s => s.toLowerCase() === name.toLowerCase());
    if (!existing) saved.subjectsJson = JSON.stringify(subjects.concat([name]));
    ensureSubjectColors();
    saved.selectedSubject = existing || name;
    beginSubjectElapsed();
    saved.sync();
    return true;
  }
  function selectSubject(name) {
    if (!subjects.includes(name)) return;
    tick();
    recordSubjectElapsed();
    saved.selectedSubject = name;
    beginSubjectElapsed();
    saved.sync();
  }
  readonly property var requiredSubjects: ["persian", "dini", "arabic"]
  function remindUnstudiedSubjects() {
    const today = localDate(now);
    if (new Date(now).getHours() < 20 || saved.subjectReminderDate === today) return;
    const missing = requiredSubjects.filter(key => !subjects.some(name =>
      name.trim().toLowerCase() === key && subjectSeconds(name) > 0));
    if (missing.length === 0) return;
    saved.subjectReminderDate = today;
    saved.sync();
    Quickshell.execDetached(["notify-send", "--app-name=Pomodoro", "--expire-time=15000",
      "Daily study reminder", "You haven't studied today: "
        + missing.map(name => name.charAt(0).toUpperCase() + name.slice(1)).join(", ") + "."]);
  }
  readonly property bool shown: saved.shown
  readonly property bool running: saved.deadline > 0 || saved.distractionPaused
  readonly property int focusMinutes: saved.focusMinutes
  readonly property int breakMinutes: saved.breakMinutes
  readonly property int phaseMinutes: saved.onBreak ? breakMinutes : focusMinutes
  readonly property string phase: saved.onBreak ? "Rest" : "Focus"
  readonly property real fraction: Math.min(1, seconds / (phaseMinutes * 60))
  property double now: Date.now()
  readonly property int seconds: saved.distractionPaused ? Math.ceil(saved.distractionRemainingMs / 1000) : running ? Math.max(0, Math.ceil((saved.deadline - now) / 1000)) : saved.pausedSeconds
  readonly property string countdown: Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0")

  readonly property int totalSeconds: Math.floor((saved.totalMilliseconds
    + (running && !saved.distractionPaused && !saved.onBreak && saved.startedAt > 0 ? Math.max(0, Math.min(now, saved.deadline) - saved.startedAt) : 0)) / 1000)
  readonly property string totalTime: Math.floor(totalSeconds / 3600) + ":"
    + String(Math.floor(totalSeconds / 60) % 60).padStart(2, "0") + ":"
    + String(totalSeconds % 60).padStart(2, "0")

  function localDate(timestamp) {
    const date = new Date(timestamp);
    return date.getFullYear() + "-" + String(date.getMonth() + 1).padStart(2, "0")
      + "-" + String(date.getDate()).padStart(2, "0");
  }
  function nextMidnight(dateKey) {
    const parts = dateKey.split("-").map(Number);
    return new Date(parts[0], parts[1] - 1, parts[2] + 1).getTime();
  }
  function formatStudyTime(milliseconds) {
    const seconds = Math.floor(milliseconds / 1000);
    return Math.floor(seconds / 3600) + ":" + String(Math.floor(seconds / 60) % 60).padStart(2, "0")
      + ":" + String(seconds % 60).padStart(2, "0");
  }
  readonly property var dailyHistory: {
    try {
      const history = JSON.parse(saved.dailyHistoryJson);
      return history && typeof history === "object" && !Array.isArray(history) ? history : {};
    } catch (e) { return {}; }
  }
  readonly property var studyDays: Object.keys(dailyHistory).sort().reverse().filter(date =>
    (Number(dailyHistory[date].milliseconds) > 0 || Number(dailyHistory[date].distractedMilliseconds) > 0)).map(date => ({
      date: date, time: formatStudyTime(dailyHistory[date].milliseconds),
      distracted: formatStudyTime(Number(dailyHistory[date].distractedMilliseconds) || 0)
    }))
  readonly property int completedStudyDays: Object.keys(dailyHistory).filter(date => Number(dailyHistory[date].milliseconds) > 0).length
  readonly property string archivedStudyTime: formatStudyTime(Object.keys(dailyHistory).reduce(
    (total, date) => total + (Number(dailyHistory[date].milliseconds) || 0), 0))

  function recordElapsed(until = now) {
    recordSubjectElapsed(until);
    if (running && !saved.distractionPaused && !saved.onBreak && saved.startedAt > 0)
      saved.totalMilliseconds += Math.max(0, Math.min(until, saved.deadline) - saved.startedAt);
    saved.startedAt = 0;
  }
  function rolloverDay() {
    const today = localDate(now);
    if (!saved.studyDate) {
      // Legacy totals have no date; retain them on the first tracked day.
      saved.studyDate = today;
      saved.sync();
      return;
    }
    if (saved.studyDate >= today) return;
    const history = JSON.parse(JSON.stringify(dailyHistory));
    while (saved.studyDate < today) {
      const boundary = nextMidnight(saved.studyDate);
      recordDistraction(boundary);
      recordElapsed(boundary);
      if (saved.totalMilliseconds > 0 || saved.distractedMilliseconds > 0) {
        history[saved.studyDate] = {
          milliseconds: saved.totalMilliseconds,
          distractedMilliseconds: saved.distractedMilliseconds,
          subjects: JSON.parse(JSON.stringify(subjectMilliseconds))
        };
      }
      saved.totalMilliseconds = 0;
      saved.distractedMilliseconds = 0;
      saved.subjectMillisecondsJson = "{}";
      saved.studyDate = localDate(boundary);
      saved.startedAt = running && !saved.distractionPaused && saved.deadline > boundary ? boundary : 0;
      saved.subjectStartedAt = running && !saved.distractionPaused && !saved.onBreak && selectedSubject && saved.deadline > boundary ? boundary : 0;
    }
    saved.dailyHistoryJson = JSON.stringify(history);
    saved.sync();
  }
  function selectPhase(rest) {
    tick();
    if (saved.onBreak === rest) return;
    const resume = running;
    recordElapsed();
    saved.deadline = 0;
    saved.distractionPaused = false;
    saved.distractionRemainingMs = 0;
    saved.onBreak = rest;
    saved.pausedSeconds = phaseMinutes * 60;
    if (resume) {
      saved.startedAt = now;
      saved.deadline = now + saved.pausedSeconds * 1000;
      if (!saved.onBreak) saved.focusStartEvent = now;
    }
    beginSubjectElapsed();
    updateDistraction();
    saved.sync();
  }
  function resetTotal() {
    tick();
    saved.totalMilliseconds = 0;
    saved.distractedMilliseconds = 0;
    distractionCheckpoint = now;
    saved.subjectMillisecondsJson = "{}";
    saved.startedAt = running && !saved.distractionPaused ? now : 0;
    beginSubjectElapsed();
    saved.sync();
  }
  Component.onCompleted: {
    // Restore the missing lessons without changing existing names or time keys.
    const restored = subjects.slice();
    for (const name of ["persian", "dini", "arabic", "stats", "social studies"]) {
      if (!restored.some(item => item.trim().toLowerCase() === name))
        restored.push(name);
    }
    if (restored.length !== subjects.length) {
      saved.subjectsJson = JSON.stringify(restored);
      saved.sync();
    }
    ensureSubjectColors();
    if (running && !saved.distractionPaused && saved.startedAt === 0) saved.startedAt = Date.now();
    // Older sessions have no subject attribution; start recording from this update.
    if (saved.subjectStartedAt === 0) beginSubjectElapsed();
    tick();
  }

  Variants {
    model: root.running && root.shown && !saved.onBreak
      ? Object.values(Shell.NiriMsg._windows)
          .filter(w => /^(org\.telegram\.desktop|TelegramDesktop|telegram-desktop)$/i.test(w.appId))
          .map(w => w.id)
      : []
    delegate: Scope {
      required property var modelData
      Component.onCompleted: {
        if (Date.now() < saved.deadline)
          Quickshell.execDetached(["niri", "msg", "action", "close-window", "--id", String(modelData)]);
      }
    }
  }

  function tick() {
    now = Date.now();
    // Do not infer browsing time while the shell was stopped or the computer slept.
    if (distractionCheckpoint === 0 || now - distractionCheckpoint > 5000 || now < distractionCheckpoint)
      distractionCheckpoint = now;
    rolloverDay();
    recordDistraction(now);
    if (saved.deadline > 0 && now >= saved.deadline) finishPhase();
    updateDistraction();
    remindUnstudiedSubjects();
  }
  function finishPhase() {
    if (!saved.onBreak) sayGoodbye();
    recordElapsed();
    saved.deadline = 0;
    saved.distractionPaused = false;
    saved.distractionRemainingMs = 0;
    saved.onBreak = !saved.onBreak;
    saved.pausedSeconds = phaseMinutes * 60;
    saved.sync();
    Quickshell.execDetached(["notify-send", "--app-name=Pomodoro", saved.onBreak ? "Focus session complete" : "Break complete",
      "Your " + phaseMinutes + "-minute " + phase.toLowerCase() + " session is ready."]);
  }
  function adjustMinutes(rest, delta) {
    tick();
    const previous = rest ? breakMinutes : focusMinutes;
    const updated = Math.max(1, Math.min(180, previous + delta));
    const change = (updated - previous) * 60;
    if (!change) return;
    if (rest) saved.breakMinutes = updated;
    else saved.focusMinutes = updated;
    if (rest === saved.onBreak) {
      if (saved.distractionPaused) saved.distractionRemainingMs = Math.max(0, saved.distractionRemainingMs + change * 1000);
      else if (running) saved.deadline += change * 1000;
      else saved.pausedSeconds = Math.max(0, saved.pausedSeconds + change);
      if (seconds === 0) { finishPhase(); return; }
    }
    saved.sync();
  }
  function toggle() {
    if (!shown) return;
    const wasRunning = running;
    tick();
    if (wasRunning && running) {
      recordElapsed();
      saved.pausedSeconds = seconds;
      saved.deadline = 0;
      saved.distractionPaused = false;
      saved.distractionRemainingMs = 0;
    } else if (!wasRunning) {
      saved.startedAt = now;
      saved.deadline = now + saved.pausedSeconds * 1000;
      if (!saved.onBreak) saved.focusStartEvent = now;
      beginSubjectElapsed();
    }
    updateDistraction();
    saved.sync();
  }
  function setShown(value) {
    if (!value && running) toggle();
    saved.shown = value;
    saved.sync();
  }
  Timer {
    interval: root.running ? 250 : 1000
    running: true
    repeat: true
    onTriggered: root.tick()
  }
}
