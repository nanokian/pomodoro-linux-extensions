import QtQuick
import ".." as Shell
import "." as Weather
Shell.Card {
  id: root
  implicitWidth: 280
  implicitHeight: 292
  readonly property var current: Weather.State.data?.current
  readonly property int code: current?.weather_code ?? -1
  readonly property bool day: current?.is_day === 1
  readonly property bool unavailable: code < 0 || Weather.State.error.length > 0
  readonly property bool failed: unavailable && !Weather.State.busy
  readonly property color ink: Shell.Theme.sidebarForeground
  readonly property color mutedInk: Qt.alpha(ink, 0.6)
  readonly property color accent: Shell.Theme.colors.selection
  Canvas {
    id: scene
    width: parent.width; height: 165
    property real time: 0
    NumberAnimation on time { from: 0; to: 100; duration: 100000; loops: Animation.Infinite; running: root.visible && Weather.State.shown }
    onTimeChanged: requestPaint()
    // The constellation sits below the moon, clear of the temperature and labels.
    readonly property var constellation: [
      Qt.point(157, 111), Qt.point(177, 103), Qt.point(190, 118),
      Qt.point(213, 106), Qt.point(231, 110)
    ]
    function drawNightSky(c) {
      c.save();
      c.fillStyle = root.ink;
      const skyOpacity = root.code < 3 ? 1 : 0.45;
      for (let i = 0; i < 32; i++) {
        const x = 138 + (i * 47 + i * i * 3) % 131;
        const y = 12 + (i * 31 + i * i * 7) % 125;
        const phase = time * Math.PI * 2 * (16 + i % 11) / 100 + i * 2.4;
        const glow = (1 + Math.cos(phase)) / 2;
        c.globalAlpha = skyOpacity * (0.25 + 0.6 * glow);
        c.beginPath();
        c.arc(x, y, 0.7 + 0.23 * (i % 4), 0, Math.PI * 2);
        c.fill();
      }
      if (root.code < 3) {
        const beat = time % 12.5;
        const segments = constellation.length - 1;
        c.lineWidth = 1;
        c.strokeStyle = root.accent;
        c.globalAlpha = 0.42 * Math.max(0, Math.min(1, (8 - beat) / 2));
        c.beginPath();
        for (let i = 0; i < segments; i++) {
          const progress = Math.min(1, Math.max(0, beat - i));
          const a = constellation[i], b = constellation[i + 1];
          c.moveTo(a.x, a.y);
          c.lineTo(a.x + (b.x - a.x) * progress, a.y + (b.y - a.y) * progress);
        }
        c.stroke();
        for (let i = 0; i < constellation.length; i++) {
          const star = constellation[i];
          const flare = Math.pow((1 + Math.cos((beat - i) * Math.PI * 2 / 6.25)) / 2, 4);
          const radius = 2 + 3 * flare;
          c.globalAlpha = 0.6 + 0.4 * flare;
          c.beginPath();
          for (let tip = 0; tip < 8; tip++) {
            const angle = tip * Math.PI / 4;
            const reach = tip % 2 === 0 ? radius : 0.9;
            const x = star.x + Math.cos(angle) * reach;
            const y = star.y + Math.sin(angle) * reach;
            if (tip === 0) c.moveTo(x, y);
            else c.lineTo(x, y);
          }
          c.closePath();
          c.fill();
        }
      }
      c.restore();
    }

    function drawSkyVisitor(c) {
      const progress = root.day ? (time % 10) / 4 : (time % 20) / 1.4;
      if (progress >= 1) return;
      c.save();
      c.globalAlpha = Math.sin(Math.PI * progress);
      c.lineCap = "round";
      c.lineWidth = 1.7;
      c.beginPath();
      if (root.day) {
        const x = 151 + 105 * progress;
        const y = 112 - 13 * Math.sin(Math.PI * progress);
        const wing = 4 * Math.sin(progress * Math.PI * 12);
        c.strokeStyle = root.mutedInk;
        c.moveTo(x - 8, y + wing);
        c.quadraticCurveTo(x - 4, y - 3, x, y + 2);
        c.quadraticCurveTo(x + 4, y - 3, x + 8, y + wing);
      } else {
        const x = 246 - 78 * progress, y = 12 + 30 * progress;
        const trail = c.createLinearGradient(x, y, x + 18, y - 7);
        trail.addColorStop(0, root.ink);
        trail.addColorStop(1, Qt.alpha(root.ink, 0));
        c.strokeStyle = trail;
        c.moveTo(x, y);
        c.lineTo(x + 18, y - 7);
      }
      c.stroke();
      c.restore();
    }

    function drawLightning(c, cloudX, cloudY, storm) {
      const interval = storm ? 5 : 12.5;
      const elapsed = time + interval - 1;
      const age = elapsed % interval;
      const duration = storm ? 0.95 : 0.65;
      if (age >= duration) return;

      const strike = Math.floor(elapsed / interval);
      const x = cloudX + 13 + (strike * 13) % 29;
      const y = cloudY + 13;
      const direction = strike % 2 === 0 ? 1 : -1;
      const strength = Math.min(1, age / 0.1) * Math.pow(1 - age / duration, 1.4);
      c.save();
      c.translate(x, y);
      c.scale(direction, storm ? 1 : 0.78);
      const glow = c.createRadialGradient(0, 0, 0, 0, 0, 40);
      glow.addColorStop(0, Qt.alpha("#e2eaff", strength * (storm ? 0.58 : 0.32)));
      glow.addColorStop(1, Qt.alpha("#e2eaff", 0));
      c.fillStyle = glow;
      c.fillRect(-40, -40, 80, 80);

      // Reveal the channel from cloud to ground, then let its glow decay.
      c.beginPath();
      c.rect(-28, 0, 56, Math.min(1, age / 0.14) * 55);
      c.clip();
      c.beginPath();
      c.moveTo(0, 0);
      c.lineTo(-10, 20);
      c.lineTo(-2, 18);
      c.lineTo(-15, 44);
      if (storm) {
        c.moveTo(-7, 28);
        c.lineTo(3, 32);
        c.lineTo(9, 41);
      }
      c.lineJoin = "round";
      c.lineCap = "round";
      c.lineWidth = storm ? 6 : 4;
      c.strokeStyle = Qt.alpha("#aac9ff", 0.45 * strength);
      c.stroke();
      c.lineWidth = storm ? 2.4 : 1.6;
      c.strokeStyle = Qt.alpha("#fff2c9", strength);
      c.stroke();
      c.restore();
    }

    function drawPrecipitation(c, snow) {
      c.save();
      c.strokeStyle = snow ? root.ink : root.accent;
      c.lineWidth = snow ? 1 : 1.5;
      c.lineCap = "round";
      for (let i = 0; i < 12; i++) {
        const phase = (time * (snow ? 0.25 : 1.25) + i * 0.37) % 1;
        const wind = snow ? 5 * Math.sin(phase * 2 * Math.PI + i) : -8 * phase;
        const x = 173 + (i * 19) % 80 + wind;
        c.globalAlpha = Math.min(1, phase * 12, (1 - phase) * 7);
        c.beginPath();
        if (snow) {
          const y = 102 + 50 * phase;
          const radius = 2 + i % 2;
          for (let arm = 0; arm < 3; arm++) {
            const angle = (phase + arm / 3) * Math.PI + i;
            const dx = radius * Math.cos(angle), dy = radius * Math.sin(angle);
            c.moveTo(x - dx, y - dy);
            c.lineTo(x + dx, y + dy);
          }
        } else if (phase < 0.8) {
          const y = 103 + 60 * phase;
          c.moveTo(x + 2, y - 6);
          c.lineTo(x, y);
        } else {
          const splash = (phase - 0.8) * 5;
          const spread = 5 * splash, rise = 3 * Math.sin(splash * Math.PI);
          c.moveTo(x - spread, 151 - rise);
          c.lineTo(x - spread - 1, 150 - rise);
          c.moveTo(x + spread, 151 - rise);
          c.lineTo(x + spread + 1, 150 - rise);
        }
        c.stroke();
      }
      c.restore();
    }
    Connections { target: root; function onCodeChanged() { scene.requestPaint(); } function onUnavailableChanged() { scene.requestPaint(); } function onDayChanged() { scene.requestPaint(); } function onInkChanged() { scene.requestPaint(); } function onAccentChanged() { scene.requestPaint(); } }
    onPaint: {
      const c = getContext("2d"); c.clearRect(0,0,width,height);
      function disc(x,y,r,color) { c.beginPath(); c.arc(x,y,r,0,Math.PI*2); c.fillStyle=color; c.fill(); }
      if (root.unavailable) {
        const phase = time * Math.PI * 2 / 4;
        const beat = time % 4;
        // A brief head shake followed by a quiet pause signals a failed request.
        const shake = root.failed && beat < 0.8 ? Math.sin(beat * Math.PI * 10) * Math.sin(beat / 0.8 * Math.PI) : 0;
        const x = 207 + shake * 5;
        const y = 73 + Math.sin(phase) * 2;
        c.save();
        c.translate(x, y);
        c.rotate(shake * 0.035);
        c.fillStyle = Qt.alpha(root.ink, 0.09);
        c.strokeStyle = Qt.alpha(root.ink, 0.65);
        c.lineWidth = 2;
        c.lineCap = "round";
        c.beginPath();
        c.moveTo(-26, 20);
        c.bezierCurveTo(-52, 20, -52, -15, -29, -16);
        c.bezierCurveTo(-25, -46, 17, -46, 23, -18);
        c.bezierCurveTo(49, -20, 54, 20, 28, 20);
        c.closePath();
        c.fill();
        c.stroke();
        // A small downturned face makes the unavailable cloud unmistakable.
        const blink = Math.max(0, 1 - Math.abs(beat - 2.4) / 0.14);
        c.save();
        c.translate(0, -5);
        c.scale(1, 1 - 0.85 * blink);
        disc(-12, 0, 2, root.mutedInk);
        disc(12, 0, 2, root.mutedInk);
        c.restore();
        c.beginPath();
        c.moveTo(-7, 9);
        c.quadraticCurveTo(0, root.failed ? 1 : 9, 7, 9);
        c.stroke();
        c.restore();
        c.save();
        c.lineCap = "round";
        c.lineWidth = 2;
        c.strokeStyle = Qt.alpha(root.ink, 0.5);
        // Wi-Fi arcs crossed out on failure; a rotating arc only during retry.
        if (root.failed) {
          for (let r = 9; r <= 17; r += 8) {
            c.beginPath(); c.arc(207, 135, r, Math.PI * 1.24, Math.PI * 1.76); c.stroke();
          }
          disc(207, 135, 2, root.mutedInk);
          c.strokeStyle = root.ink;
          c.beginPath(); c.moveTo(192, 116); c.lineTo(221, 138); c.stroke();
        } else {
          c.beginPath(); c.arc(207, 125, 9, time * 4, time * 4 + Math.PI * 1.4); c.stroke();
        }
        c.restore();
        return;
      }
      if (!root.day) drawNightSky(c);
      if (root.code < 3) {
        drawSkyVisitor(c);
        const cycle = time * Math.PI * 2 / 5;
        const pulse = (1 - Math.cos(cycle)) / 2;
        const x = 211, y = 62 - (root.day ? 0 : 5 * pulse);
        c.save();
        if (!root.day) {
          c.translate(x, y);
          c.rotate(Math.sin(cycle) * 0.14);
          c.translate(-x, -y);
        }
        disc(x,y,38 + (root.day ? 5 * pulse : 0),Qt.alpha(root.day ? root.accent : root.ink, 0.06));
        disc(x,y,27,Qt.alpha(root.day ? root.accent : root.ink, 0.12));
        disc(x,y,19,root.day ? root.accent : root.ink);
        if (!root.day) {
          // Slide a soft shadow across the moon, then return to the crescent.
          const phase = (time % 20) / 20;
          const shadow = Math.pow(Math.sin(Math.PI * phase), 4);
          c.save();
          c.beginPath();
          c.arc(x, y, 19, 0, Math.PI * 2);
          c.clip();
          disc(x, y, 19, Qt.alpha("#b56c57", shadow * 0.75));
          c.globalCompositeOperation = "destination-out";
          disc(x + 9 - shadow * 9, y - 7 + shadow * 7, 17, Qt.alpha("black", 0.98 - shadow * 0.28));
          c.restore();
        }
        else {
          c.strokeStyle = root.accent;
          c.lineWidth = 2;
          c.lineCap = "round";
          for (let i = 0; i < 8; i++) {
            const angle = i * Math.PI / 4 + time * Math.PI / 25;
            const reach = 33 + 4 * Math.sin(cycle + i * Math.PI / 4);
            c.beginPath();
            c.moveTo(x + Math.cos(angle) * 25, y + Math.sin(angle) * 25);
            c.lineTo(x + Math.cos(angle) * reach, y + Math.sin(angle) * reach);
            c.stroke();
          }
        }
        c.restore();
      }
      if (root.code > 1) {
        const drift = time * Math.PI / 5;
        const x = 184 + Math.sin(drift) * 9, y = 81 + Math.cos(drift) * 2;
        const lift = 4 * Math.sin(2 * drift);
        const shade=Qt.alpha(root.ink, root.code >= 51 ? 0.55 : 0.85);
        c.beginPath();
        c.moveTo(x, y + 18);
        c.bezierCurveTo(x - 25, y + 18, x - 24, y - 20, x + 1, y - 19);
        c.bezierCurveTo(x + 6, y - 45 - lift, x + 42, y - 46 - lift, x + 48, y - 20);
        c.bezierCurveTo(x + 74, y - 22, x + 76, y + 18, x + 49, y + 18);
        c.closePath();
        c.fillStyle = shade;
        c.fill();
        if (root.code >= 51) {
          const snow=(root.code>=71 && root.code<=77) || root.code===85 || root.code===86;
          drawPrecipitation(c, snow);
        }
        const storm = root.code >= 95;
        const rain = (root.code >= 61 && root.code <= 67) || (root.code >= 80 && root.code <= 82);
        if (rain || storm) drawLightning(c, x, y, storm);
        if(root.code===45 || root.code===48){c.strokeStyle=Qt.alpha(root.ink, 0.4);c.lineWidth=3;for(let i=0;i<3;i++){c.beginPath();c.moveTo(163+Math.sin(time+i)*8,112+i*10);c.lineTo(245,112+i*10);c.stroke();}}
      }
    }
  }
  Column {
    id: currentConditions
    property real reveal: 1
    NumberAnimation on reveal {
      running: root.visible && Weather.State.shown
      from: 0; to: 1; duration: 260; easing.type: Easing.OutCubic
    }
    x: 18; y: 17 + 6 * (1 - reveal); spacing: 7
    opacity: reveal
    Text { text: "TEHRAN"; color: root.mutedInk; font.family: Shell.Theme.fontFamily; font.pixelSize: 11; font.letterSpacing: 2 }
    Text { text: root.current ? Math.round(root.current.temperature_2m) + "°" : "—°"; color: root.ink; font.family: Shell.Theme.plexFontFamily; font.pixelSize: 46 }
    Text { text: root.unavailable ? (Weather.State.busy ? "Connecting…" : "Weather unavailable") : Weather.State.description(root.code, root.day); color: root.ink; font.family: Shell.Theme.fontFamily; font.pixelSize: 13 }
  }
  Rectangle {
    x: 18; y: 158; width: parent.width-36; height: 1
    color: Qt.alpha(root.ink, 0.12)
    clip: true
    Rectangle {
      id: refreshSweep
      visible: root.visible && Weather.State.shown && Weather.State.busy
      width: parent.width / 3; height: parent.height
      color: root.accent
      NumberAnimation on x {
        running: refreshSweep.visible
        from: -refreshSweep.width; to: refreshSweep.parent.width
        duration: 950; loops: Animation.Infinite
        easing.type: Easing.InOutSine
      }
    }
  }
  Column {
    x: 18; y: 184; spacing: 9
    visible: root.unavailable && !root.current
    Text { text: root.failed ? "Couldn’t load weather" : "Fetching weather…"; color: root.ink; font.family: Shell.Theme.fontFamily; font.pixelSize: 14 }
    Text { text: root.failed ? "Check your connection, then tap to retry." : "Waiting for a response."; width: 244; wrapMode: Text.WordWrap; color: root.mutedInk; font.family: Shell.Theme.fontFamily; font.pixelSize: 12 }
  }
  Row {
    x: 18; y: 172; spacing: 8
    Repeater {
      model: Weather.State.data ? 3 : 0
      delegate: Column {
        id: forecastDay
        required property int index
        readonly property var daily: Weather.State.data.daily
        property real reveal: 0
        opacity: reveal
        transform: Translate { y: (1 - forecastDay.reveal) * 8 }
        SequentialAnimation {
          running: root.visible && Weather.State.shown
          PropertyAction { target: forecastDay; property: "reveal"; value: 0 }
          PauseAnimation { duration: forecastDay.index * 65 }
          NumberAnimation {
            target: forecastDay; property: "reveal"
            to: 1; duration: 240; easing.type: Easing.OutCubic
          }
        }
        width: 76; spacing: 7
        Text { text: index === 0 ? "Today" : index === 1 ? "Tomorrow" : Qt.formatDate(new Date(daily.time[index]+"T12:00:00"), "ddd"); color: root.mutedInk; font.family: Shell.Theme.fontFamily; font.pixelSize: 11 }
        Text { text: Weather.State.description(daily.weather_code[index], true); width: 76; elide: Text.ElideRight; color: root.ink; font.family: Shell.Theme.fontFamily; font.pixelSize: 10 }
        Text { text: Math.round(daily.temperature_2m_max[index])+"° / "+Math.round(daily.temperature_2m_min[index])+"°"; color: root.ink; font.family: Shell.Theme.plexFontFamily; font.pixelSize: 13 }
        Text { text: (daily.precipitation_probability_max[index] ?? "—")+"% rain"; color: root.mutedInk; font.family: Shell.Theme.fontFamily; font.pixelSize: 10 }
      }
    }
  }
  Text {
    x: 18; y: 267; width: parent.width-36
    text: Weather.State.error ? (root.current ? "Outdated · tap to retry" : Weather.State.error) : "Open-Meteo · " + (Weather.State.busy ? "Updating…" : Weather.State.updated)
    color: root.mutedInk; font.family: Shell.Theme.fontFamily; font.pixelSize: 10; elide: Text.ElideRight
  }
  MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Weather.State.refresh(); Accessible.role: Accessible.Button; Accessible.name: "Refresh Tehran weather" }
}
