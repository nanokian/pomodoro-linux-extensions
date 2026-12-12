pragma ComponentBehavior: Bound
import QtQuick
import ".." as Shell
import "." as Calendar

Shell.Card {
  id: root
  required property bool expanded
  property bool subjectsOpen: false
  property bool historyOpen: false
  property bool resetArmed: false
  readonly property bool timerView: expanded && !subjectsOpen && !historyOpen
  readonly property string actionText: Calendar.Pomodoro.running ? "Ⅱ  Pause session"
      : "▶  " + (Calendar.Pomodoro.seconds < Calendar.Pomodoro.phaseMinutes * 60 ? "Resume " : "Start ") + Calendar.Pomodoro.phase.toLowerCase()
  onSubjectsOpenChanged: resetArmed = false
  onHistoryOpenChanged: resetArmed = false
  Timer { id: resetConfirmation; interval: 3500; onTriggered: root.resetArmed = false }
  readonly property bool editingSubjects: expanded && subjectsOpen
  onExpandedChanged: {
    openingFlourish.stop();
    if (expanded) openingFlourish.start();
    else { subjectsOpen = false; historyOpen = false; resetArmed = false; flourish = 1; }
  }
  property real flourish: 1
  NumberAnimation {
    id: openingFlourish
    target: root; property: "flourish"
    from: 0; to: 1; duration: 200
    easing.type: Easing.Linear
  }
  function reveal(stage) {
    const progress = Math.max(0, Math.min(1, (flourish - stage * 0.075) / 0.6));
    return 1 - Math.pow(1 - progress, 3);
  }
  readonly property alias dragging: grip.dragging
  property point windowPosition: Qt.point(0, 0)
  readonly property bool ticking: Calendar.Pomodoro.running && !Calendar.Pomodoro.distractionPaused
  onTickingChanged: if (visible && Calendar.Pomodoro.shown) phasePulse.restart()
  readonly property alias dragPosition: grip.dragPosition
  signal dropped(point position)
  signal expansionRequested
  property real expansionProgress: expanded ? 1 : 0
  Behavior on expansionProgress {
    NumberAnimation {
      duration: root.expanded ? 110 : 140
      easing.type: Easing.OutCubic
    }
  }
  implicitWidth: 204 + 60 * expansionProgress
  implicitHeight: 84 + 458 * expansionProgress
  readonly property color ink: Shell.Theme.sidebarForeground
  property color ringColor: Calendar.Pomodoro.distractionPaused ? "#F2BD6B" : Calendar.Pomodoro.subjectColor(Calendar.Pomodoro.selectedSubject)
  Behavior on ringColor { ColorAnimation { duration: 400 } }

  Connections {
    target: Calendar.Pomodoro
    function onPhaseChanged() { phasePulse.restart(); }
  }

  component Control: Shell.ActionButton {
    enhancedFeedback: false
    required property string label
    scale: interactive && controlHover.hovered ? 1.02 : 1
    Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: 160 } }
    HoverHandler { id: controlHover }
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: if (interactive) clicked()
    activeFocusOnTab: interactive
    Keys.onSpacePressed: if (interactive) clicked()
    Keys.onReturnPressed: if (interactive) clicked()
  }

  Item {
    id: dial
    width: 64 + 120 * root.expansionProgress
    height: width
    x: 8 + ((root.width - width) / 2 - 8) * root.expansionProgress
    y: 10 + 22 * root.expansionProgress
    scale: dialPointer.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    transform: Scale {
      origin.x: dial.width / 2; origin.y: dial.height / 2
      xScale: 1 + 0.055 * Math.sin(root.flourish * Math.PI * 2) * (1 - root.flourish)
      yScale: xScale
    }
    Rectangle {
      anchors.fill: parent
      anchors.margins: 2
      radius: width / 2
      color: "transparent"
      border.width: 1.5
      border.color: root.ringColor
      scale: 0.78 + 0.28 * root.flourish
      opacity: root.expanded ? 0.5 * Math.sin(Math.PI * root.flourish) : 0
      visible: opacity > 0.001
    }
    Rectangle {
      id: halo
      anchors.fill: parent
      anchors.margins: root.expanded ? 12 : 6
      radius: width / 2
      color: root.ringColor
      opacity: 0
      SequentialAnimation on opacity {
        running: root.visible && Calendar.Pomodoro.shown && Calendar.Pomodoro.running && !Calendar.Pomodoro.distractionPaused
        loops: Animation.Infinite
        NumberAnimation { from: 0.03; to: 0.13; duration: 1800; easing.type: Easing.InOutSine }
        NumberAnimation { from: 0.13; to: 0.03; duration: 1800; easing.type: Easing.InOutSine }
        onStopped: halo.opacity = 0
      }
    }
    Rectangle {
      id: phaseGlow
      anchors.fill: parent
      anchors.margins: 3
      radius: width / 2
      color: "transparent"
      border.color: root.ringColor
      border.width: 2
      opacity: 0
      property real ripple: 1
      scale: 0.78 + ripple * 0.22
      ParallelAnimation {
        id: phasePulse
        NumberAnimation { target: phaseGlow; property: "ripple"; from: 0; to: 1; duration: 650; easing.type: Easing.OutCubic }
        SequentialAnimation {
          NumberAnimation { target: phaseGlow; property: "opacity"; from: 0; to: 0.65; duration: 100 }
          NumberAnimation { target: phaseGlow; property: "opacity"; to: 0; duration: 550; easing.type: Easing.OutCubic }
        }
      }
    }
    Item {
      id: orbit
      anchors.fill: parent
      opacity: root.ticking && root.visible && Calendar.Pomodoro.shown ? 0.7 : 0
      Behavior on opacity { NumberAnimation { duration: 350 } }
      Item {
        anchors.fill: parent
        Repeater {
          model: 10
          Item {
            required property int index
            anchors.fill: parent
            rotation: -(root.expanded ? 3 : 6) * (index + 1)
            Rectangle {
              anchors.horizontalCenter: parent.horizontalCenter
              y: -2 - height / 2
              width: 3.6 - parent.index * 0.26
              height: width
              radius: width / 2
              color: root.ringColor
              opacity: 0.9 - parent.index * 0.085
            }
          }
        }
        Rectangle {
          anchors.horizontalCenter: parent.horizontalCenter
          y: -8
          width: 12; height: width; radius: 6
          color: Qt.alpha(root.ringColor, 0.24)
          Rectangle {
            anchors.centerIn: parent
            width: 5; height: width; radius: 2.5
            color: root.ringColor
            border.color: Qt.alpha("white", 0.7)
          }
        }
      }
      RotationAnimation on rotation {
        running: orbit.opacity > 0
        from: 0; to: 360; duration: 12000; loops: Animation.Infinite
      }
    }
    // Light up the inner minute marks in sequence, then follow the comet.
    Item {
      id: minuteMarks
      anchors.fill: parent
      visible: root.expanded
      opacity: root.expansionProgress
      property real sweep: 1
      NumberAnimation on sweep {
        running: root.expanded && root.visible && Calendar.Pomodoro.shown
        from: 0; to: 1; duration: 850
        easing.type: Easing.OutCubic
      }
      Repeater {
        model: root.expanded ? 60 : 0
        Item {
          required property int index
          anchors.fill: parent
          rotation: index * 6
          readonly property real revealAmount: Math.min(1, Math.max(0, minuteMarks.sweep * 68 - index))
          readonly property real light: orbit.opacity * Math.pow(
              (1 + Math.cos((rotation - orbit.rotation) * Math.PI / 180)) / 2, 32)
          Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 15 + 5 * (1 - parent.revealAmount)
            width: parent.index % 5 === 0 ? 2 : 1
            height: (width === 2 ? 6 : 3) + 4 * parent.light
            radius: width / 2
            color: root.ringColor
            opacity: parent.revealAmount * Math.min(1, (width === 2 ? 0.55 : 0.22) + parent.light)
          }
        }
      }
    }
    Canvas {
      id: ring
      anchors.fill: parent
      property real fraction: Calendar.Pomodoro.fraction
      Behavior on fraction { NumberAnimation { duration: 240 } }
      property real strokeWidth: 3 + Math.max(0, Math.min(1, (width - 64) / 120)) * 4
      onStrokeWidthChanged: requestPaint()
      property color stroke: root.ringColor
      property color track: Qt.alpha(root.ink, 0.10)
      onFractionChanged: requestPaint()
      onStrokeChanged: requestPaint()
      onTrackChanged: requestPaint()
      onWidthChanged: requestPaint()
      onPaint: {
        const ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        const mid = width / 2;
        ctx.lineWidth = strokeWidth;
        const radius = mid - ctx.lineWidth;
        ctx.lineCap = "round";
        ctx.beginPath();
        ctx.arc(mid, mid, radius, 0, Math.PI * 2);
        ctx.strokeStyle = track;
        ctx.stroke();
        if (fraction <= 0) return;
        ctx.beginPath();
        ctx.arc(mid, mid, radius, -Math.PI / 2, Math.PI * (2 * fraction - 0.5));
        ctx.strokeStyle = stroke;
        ctx.stroke();
        if (root.expanded) {
          const angle = Math.PI * (2 * fraction - 0.5);
          ctx.beginPath();
          ctx.arc(mid + radius * Math.cos(angle), mid + radius * Math.sin(angle), 4, 0, Math.PI * 2);
          ctx.fillStyle = root.ink;
          ctx.fill();
        }
      }
    }
    Rectangle {
      anchors.fill: parent
      anchors.margins: root.expanded ? 17 : 9
      radius: width / 2
      color: Qt.alpha(root.ringColor, dialPointer.containsMouse ? 0.14 : 0.06)
      Behavior on color { ColorAnimation { duration: 150 } }
    }
    Text {
      id: timerStatus
      anchors.horizontalCenter: parent.horizontalCenter
      y: parent.height * 0.23
      width: parent.width * 0.68; height: 14
      horizontalAlignment: Text.AlignHCenter
      fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9
      opacity: Math.max(0, Math.min(1, (dial.width - 144) / 40))
      visible: opacity > 0
      text: Calendar.Pomodoro.phase.toUpperCase()
      color: Qt.alpha(root.ink, 0.65)
      font.family: Shell.Theme.fontFamily
      font.pixelSize: 11
      onTextChanged: if (root.visible && Calendar.Pomodoro.shown) statusMotion.restart()
      transform: Scale { id: statusScale; origin.x: timerStatus.width / 2; origin.y: timerStatus.height / 2 }
      SequentialAnimation {
        id: statusMotion
        NumberAnimation { target: statusScale; property: "xScale"; from: 0.92; to: 1.04; duration: 160; easing.type: Easing.OutCubic }
        NumberAnimation { target: statusScale; property: "xScale"; to: 1; duration: 180; easing.type: Easing.OutCubic }
      }
      font.letterSpacing: 2
    }
    Text {
      anchors.centerIn: parent
      // Fit inside the ring at every size, including while collapsing.
      width: parent.width * 0.70
      height: parent.height * 0.30
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      fontSizeMode: Text.Fit
      minimumPixelSize: 8
      wrapMode: Text.NoWrap
      text: Calendar.Pomodoro.countdown
      transform: Translate { id: tickOffset }
      onTextChanged: if (root.visible && Calendar.Pomodoro.shown && root.ticking) tickMotion.restart()
      NumberAnimation {
        id: tickMotion
        target: tickOffset; property: "y"
        from: root.expanded ? 2 : 1; to: 0; duration: 180; easing.type: Easing.OutCubic
      }
      color: root.ink
      font.family: Shell.Theme.plexFontFamily
      font.pixelSize: 15 + Math.max(0, dial.width - 64) * 23 / 120
    }
    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      y: parent.height * 0.67
      width: parent.width * 0.68; height: 15
      horizontalAlignment: Text.AlignHCenter
      fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9
      opacity: Math.max(0, Math.min(1, (dial.width - 144) / 40))
      visible: opacity > 0
      text: Calendar.Pomodoro.distractionPaused ? "Paused · switch back"
          : root.pipHappy ? "Welcome back!"
          : root.ticking ? "Ends " + Qt.formatTime(new Date(Calendar.Pomodoro.now + Calendar.Pomodoro.seconds * 1000), "HH:mm")
          : Calendar.Pomodoro.seconds < Calendar.Pomodoro.phaseMinutes * 60 ? "▶  Tap to resume" : "▶  Tap to start"
      color: Qt.alpha(root.ink, 0.75)
      font.family: Shell.Theme.fontFamily
      font.pixelSize: 11
    }
    MouseArea {
      id: dialPointer
      hoverEnabled: true
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: Calendar.Pomodoro.toggle()
      Accessible.role: Accessible.Button
      Accessible.name: (Calendar.Pomodoro.running ? "Pause " : "Start ") + Calendar.Pomodoro.phase + " timer"
      Accessible.onPressAction: Calendar.Pomodoro.toggle()
    }
  }

  // The companion beside the card celebrates a return to focus.
  Timer { id: welcome; interval: 3800 }
  Connections {
    target: Calendar.Pomodoro
    function onDistractionPausedChanged() {
      if (Calendar.Pomodoro.distractionPaused) welcome.stop();
      else Qt.callLater(function() { if (root.ticking && Calendar.Pomodoro.phase === "Focus") welcome.restart(); });
    }
  }
  readonly property bool pipAlert: Calendar.Pomodoro.distractionPaused
  readonly property bool pipHappy: welcome.running && root.ticking && Calendar.Pomodoro.phase === "Focus"
  Column {
    x: 82
    y: (84 - height) / 2
    opacity: Math.max(0, 1 - root.expansionProgress * 4)
    visible: opacity > 0
    spacing: 5
    Text { width: 90; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9; text: (root.pipAlert ? "Refocus" : root.pipHappy ? "Nice!" : Calendar.Pomodoro.phase) + "  ⌄"; color: root.ink; font.family: Shell.Theme.fontFamily; font.pixelSize: 13 }
    Text { text: "Today " + Calendar.Pomodoro.totalTime; color: root.ink; font.family: Shell.Theme.plexFontFamily; font.pixelSize: 10 }
    Text {
      text: Calendar.Pomodoro.completedStudyDays + " days saved"
      color: Qt.alpha(root.ink, 0.65); font.family: Shell.Theme.fontFamily; font.pixelSize: 10
    }
    Text {
      width: 90; elide: Text.ElideRight
      text: Calendar.Pomodoro.selectedSubject
      visible: text.length > 0
      color: Qt.alpha(root.ink, 0.65); font.family: Shell.Theme.fontFamily; font.pixelSize: 10
    }
  }
  MouseArea {
    x: dial.x + dial.width; width: root.width - x; height: parent.height
    visible: !root.expanded
    cursorShape: Qt.PointingHandCursor
    onClicked: root.expansionRequested()
    Accessible.role: Accessible.Button
    Accessible.name: "Open Pomodoro timer controls"
    Accessible.onPressAction: root.expansionRequested()
  }
  Control {
    opacity: root.expansionProgress
    visible: opacity > 0
    enabled: root.expanded
    anchors.right: parent.right; anchors.rightMargin: 8; y: 8
    width: 30; height: 30; text: "×"; label: "Collapse timer"
    onClicked: root.expansionRequested()
  }
  Control {
    x: 16; y: 226 + 8 * (1 - root.expansionProgress); width: root.width - 32; height: 36
    opacity: root.expansionProgress
    visible: opacity > 0
    enabled: root.expanded
    text: root.actionText
    label: Calendar.Pomodoro.running ? "Pause timer session" : "Start or resume timer session"
    color: Qt.alpha(root.ringColor, 0.18)
    border.width: 1; border.color: Qt.alpha(root.ringColor, 0.55)
    textOpacity: 1
    onClicked: Calendar.Pomodoro.toggle()
  }
  Column {
    id: timerControls
    objectName: "timerControls"
    opacity: root.timerView ? 1 : 0
    visible: opacity > 0
    enabled: root.timerView
    Behavior on opacity { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
    x: 16; y: 272; width: root.width - 32; spacing: 5
    transform: Translate { y: (1 - timerControls.opacity) * 6 }
    Row {
      opacity: root.reveal(0)
      transform: Translate { y: 12 * (1 - root.reveal(0)) }
      spacing: 6
      Repeater {
        model: ["Focus", "Rest"]
        delegate: Control {
          required property string modelData
          width: 113; height: 32
          text: modelData
          color: Calendar.Pomodoro.phase === modelData ? Qt.alpha(root.ringColor, 0.25) : Qt.alpha(root.ink, 0.04)
          border.width: Calendar.Pomodoro.phase === modelData ? 1 : 0
          border.color: Qt.alpha(root.ringColor, 0.65)
          textOpacity: Calendar.Pomodoro.phase === modelData ? 1 : 0.55
          label: "Switch to " + modelData.toLowerCase()
          onClicked: Calendar.Pomodoro.selectPhase(modelData === "Rest")
        }
      }
    }
    Row {
      opacity: root.reveal(1)
      transform: Translate { y: 12 * (1 - root.reveal(1)) }
      width: parent.width; spacing: 6
      Rectangle {
        width: (parent.width - 6) / 2; height: 58; radius: 10
        color: Qt.alpha(root.ringColor, 0.09)
        Behavior on color { ColorAnimation { duration: 400 } }
        Text { x: 9; y: 8; text: "STUDIED TODAY"; color: Qt.alpha(root.ink, 0.7); font.family: Shell.Theme.fontFamily; font.pixelSize: 9; font.letterSpacing: 0.4 }
        Text { x: 9; y: 29; width: parent.width - 18; height: 20; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10; text: Calendar.Pomodoro.totalTime; color: root.ink; font.family: Shell.Theme.plexFontFamily; font.pixelSize: 16 }
      }
      Rectangle {
        width: (parent.width - 6) / 2; height: 58; radius: 10
        color: Qt.alpha(root.ink, 0.05)
        Text { x: 9; y: 8; text: "DISTRACTED"; color: Qt.alpha(root.ink, 0.7); font.family: Shell.Theme.fontFamily; font.pixelSize: 9; font.letterSpacing: 0.4 }
        Text { x: 9; y: 29; width: parent.width - 18; height: 20; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10; text: Calendar.Pomodoro.distractedTime; color: Calendar.Pomodoro.distractionPaused ? root.ringColor : root.ink; font.family: Shell.Theme.plexFontFamily; font.pixelSize: 16 }
      }
    }
    Row {
      opacity: root.reveal(2)
      transform: Translate { y: 12 * (1 - root.reveal(2)) }
      width: parent.width; spacing: 6
      Text {
        width: parent.width - 64; height: 26; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
        text: Calendar.Pomodoro.completedStudyDays + " days · " + Calendar.Pomodoro.archivedStudyTime
        color: Qt.alpha(root.ink, 0.7); font.family: Shell.Theme.fontFamily; font.pixelSize: 11
      }
      Control {
        objectName: "resetToday"
        width: 58; height: 26
        text: root.resetArmed ? "Clear?" : "Reset"
        label: root.resetArmed ? "Confirm reset of today’s totals" : "Reset today’s totals"
        color: root.resetArmed ? Qt.alpha(root.ringColor, 0.25) : Qt.alpha(root.ink, 0.05)
        onClicked: {
          if (root.resetArmed) {
            Calendar.Pomodoro.resetTotal();
            root.resetArmed = false;
            resetConfirmation.stop();
          } else {
            root.resetArmed = true;
            resetConfirmation.restart();
          }
        }
      }
    }
    Text {
      width: parent.width; height: 14; elide: Text.ElideRight
      opacity: root.reveal(3)
      transform: Translate { y: 12 * (1 - root.reveal(3)) }
      text: !Calendar.Pomodoro.distractionTracking ? "Social media tracking off"
          : Calendar.Pomodoro.distractionPaused ? "Switch back to resume focus"
          : root.pipHappy ? "Welcome back! Timer resumed"
          : "Social media protection on"
      color: Qt.alpha(root.ink, 0.7); font.family: Shell.Theme.fontFamily; font.pixelSize: 10
    }
    Row {
      spacing: 5
      opacity: root.reveal(4)
      Repeater {
        model: [[15, 3], [25, 5], [50, 10]]
        delegate: Control {
          required property var modelData
          readonly property bool selected: Calendar.Pomodoro.focusMinutes === modelData[0]
              && Calendar.Pomodoro.breakMinutes === modelData[1]
          width: 74; height: 30
          text: modelData[0] + " / " + modelData[1]
          label: modelData[0] + " minutes focus, " + modelData[1] + " minutes rest"
          interactive: !Calendar.Pomodoro.running && Calendar.Pomodoro.seconds === Calendar.Pomodoro.phaseMinutes * 60
          color: Qt.alpha(selected ? root.ringColor : root.ink, selected ? 0.24 : 0.06)
          border.width: selected ? 1 : 0
          border.color: Qt.alpha(root.ringColor, 0.65)
          onClicked: {
            Calendar.Pomodoro.adjustMinutes(false, modelData[0] - Calendar.Pomodoro.focusMinutes);
            Calendar.Pomodoro.adjustMinutes(true, modelData[1] - Calendar.Pomodoro.breakMinutes);
          }
        }
      }
    }
    Repeater {
      model: ["Focus", "Rest"]
      delegate: Item {
        id: durationRow
        required property string modelData
        readonly property bool rest: modelData === "Rest"
        opacity: root.reveal(rest ? 6 : 5)
        transform: Translate { y: 12 * (1 - root.reveal(durationRow.rest ? 6 : 5)) }
        readonly property int minutes: rest ? Calendar.Pomodoro.breakMinutes : Calendar.Pomodoro.focusMinutes
        width: parent.width; height: 34
        Text {
          anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
          text: durationRow.modelData; color: root.ink; font.family: Shell.Theme.fontFamily; font.pixelSize: 14
        }
        Control {
          x: parent.width - 132; width: 34; height: 34
          text: "−"; label: "Remove one " + durationRow.modelData + " minute"
          interactive: durationRow.minutes > 1
          onClicked: Calendar.Pomodoro.adjustMinutes(durationRow.rest, -1)
        }
        Text {
          x: parent.width - 98; width: 64; anchors.verticalCenter: parent.verticalCenter
          horizontalAlignment: Text.AlignHCenter
          text: durationRow.minutes + " min"; color: root.ink; font.family: Shell.Theme.fontFamily; font.pixelSize: 13
        }
        Control {
          anchors.right: parent.right; width: 34; height: 34
          text: "+"; label: "Add one " + durationRow.modelData + " minute"
          interactive: durationRow.minutes < 180
          onClicked: Calendar.Pomodoro.adjustMinutes(durationRow.rest, 1)
        }
      }
    }
  }
  Rectangle {
    opacity: root.expansionProgress
    visible: opacity > 0
    x: root.subjectsOpen ? 96 : root.historyOpen ? 174 : 40
    y: 4; width: root.subjectsOpen ? 74 : root.historyOpen ? 48 : 52
    height: 24; radius: 8; color: Qt.alpha(root.ringColor, 0.18)
    Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: 200 } }
  }
  Row {
    x: 40; y: 4; spacing: 4
    opacity: root.expansionProgress
    visible: opacity > 0
    enabled: root.expanded
    Control {
      width: 52; height: 24; text: "Timer"; color: "transparent"; label: "Show timer controls"
      textOpacity: root.subjectsOpen || root.historyOpen ? 0.5 : 1
      onClicked: { root.subjectsOpen = false; root.historyOpen = false; }
    }
    Control {
      width: 74; height: 24; text: "Subjects"; color: "transparent"; label: "Show study subjects"
      textOpacity: root.subjectsOpen ? 1 : 0.5
      onClicked: { root.subjectsOpen = true; root.historyOpen = false; }
    }
    Control {
      width: 48; height: 24; text: "Days"; color: "transparent"; label: "Show saved study days"
      textOpacity: root.historyOpen ? 1 : 0.5
      onClicked: { root.subjectsOpen = false; root.historyOpen = true; }
    }
  }
  Item {
    x: 16; y: 272; width: root.width - 32; height: root.height - y - 16
    id: historyView
    opacity: root.expanded && root.historyOpen ? 1 : 0
    visible: opacity > 0; enabled: root.expanded && root.historyOpen
    Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    transform: Translate { y: (1 - historyView.opacity) * 6 }
    readonly property string today: Calendar.Pomodoro.localDate(Calendar.Pomodoro.now)
    readonly property var week: {
      const days = []
      const date = new Date(today + "T12:00:00")
      date.setDate(date.getDate() - 6)
      for (let i = 0; i < 7; ++i) {
        const key = Calendar.Pomodoro.localDate(date.getTime())
        const entry = Calendar.Pomodoro.dailyHistory[key]
        days.push({ label: Qt.formatDate(date, "ddd"), ms: Number(entry?.milliseconds) || 0 })
        date.setDate(date.getDate() + 1)
      }
      return days
    }
    readonly property real liveMs: Calendar.Pomodoro.totalSeconds * 1000
    readonly property real peak: Math.max(60000, liveMs, ...week.slice(0, 6).map(d => d.ms))
    readonly property real total: week.slice(0, 6).reduce((sum, d) => sum + d.ms, liveMs)
    Text {
      text: "Last 7 days"
      color: root.ink; font.family: Shell.Theme.fontFamily; font.pixelSize: 13; font.bold: true
    }
    Text {
      anchors.right: parent.right
      text: Calendar.Pomodoro.formatStudyTime(historyView.total)
      color: root.ink; font.family: Shell.Theme.plexFontFamily; font.pixelSize: 13
    }
    Row {
      y: 22; spacing: 6
      Repeater {
        model: historyView.week
        delegate: Item {
          id: bar
          required property int index
          required property var modelData
          width: 28; height: 66
          readonly property real ms: index === 6 ? historyView.liveMs : modelData.ms
          Rectangle {
            width: 22; height: 46; radius: 6; x: 3
            color: Qt.alpha(root.ink, 0.055)
            Rectangle {
              anchors.bottom: parent.bottom
              width: parent.width; radius: Math.min(6, height / 2)
              height: root.historyOpen && bar.ms > 0 ? Math.max(3, 46 * bar.ms / historyView.peak) : 0
              color: Qt.alpha(root.ringColor, bar.index === 6 ? 1 : 0.57)
              Behavior on height { NumberAnimation { duration: 360; easing.type: Easing.OutCubic } }
            }
          }
          Text {
            y: 49; width: parent.width; horizontalAlignment: Text.AlignHCenter
            text: bar.index === 6 ? "Today" : bar.modelData.label
            font.family: Shell.Theme.fontFamily; font.pixelSize: 9
            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 7
            color: Qt.alpha(root.ink, bar.index === 6 ? 1 : 0.7)
          }
        }
      }
    }
    Text {
      y: 91; width: parent.width; elide: Text.ElideRight
      text: "Today  " + Calendar.Pomodoro.totalTime + "   ·   Distracted  " + Calendar.Pomodoro.distractedTime
      color: root.ink; font.family: Shell.Theme.fontFamily; font.pixelSize: 10
      fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8
    }
    Text {
      y: 114; width: parent.width; elide: Text.ElideRight
      text: Calendar.Pomodoro.completedStudyDays + " STUDY DAYS · " + Calendar.Pomodoro.archivedStudyTime
      color: Qt.alpha(root.ink, 0.65); font.family: Shell.Theme.fontFamily; font.pixelSize: 11
    }
    ListView {
      id: dayList
      y: 134; width: parent.width; height: Math.max(0, parent.height - y)
      clip: true; spacing: 4; boundsBehavior: Flickable.StopAtBounds
      model: Calendar.Pomodoro.studyDays
      delegate: Rectangle {
        id: dayRow
        required property var modelData
        width: dayList.width; height: 50; radius: 8
        color: Qt.alpha(root.ink, 0.04)
        Text {
          anchors.left: parent.left; anchors.leftMargin: 8; y: 7
          text: dayRow.modelData.date; color: root.ink; font.family: Shell.Theme.fontFamily; font.pixelSize: 12
        }
        Text {
          anchors.right: parent.right; anchors.rightMargin: 8; y: 7
          text: dayRow.modelData.time; color: root.ink; font.family: Shell.Theme.plexFontFamily; font.pixelSize: 12
        }
        Text {
          x: 8; y: 29; width: parent.width - 16; elide: Text.ElideRight
          text: "Distracted " + dayRow.modelData.distracted
          color: Qt.alpha(root.ink, 0.7); font.family: Shell.Theme.fontFamily; font.pixelSize: 10
        }
      }
      Text {
        anchors.centerIn: parent; width: parent.width; horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap; visible: dayList.count === 0
        text: "Your study day is saved at midnight."
        color: Qt.alpha(root.ink, 0.65); font.family: Shell.Theme.fontFamily; font.pixelSize: 12
      }
    }
  }
  Item {
    x: 16; y: 272; width: root.width - 32; height: root.height - y - 16
    id: subjectsView
    opacity: root.editingSubjects ? 1 : 0
    visible: opacity > 0; enabled: root.editingSubjects
    Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    transform: Translate { y: (1 - subjectsView.opacity) * 6 }
    Text {
      text: "SUBJECT · FOCUS TIME"; color: Qt.alpha(root.ink, 0.6)
      font.family: Shell.Theme.fontFamily; font.pixelSize: 10; font.letterSpacing: 1
    }
    ListView {
      id: subjectList
      y: 22; width: parent.width; height: parent.height - 68
      clip: true; spacing: 4; boundsBehavior: Flickable.StopAtBounds
      model: Calendar.Pomodoro.subjects
      delegate: Item {
        id: subjectRow
        required property string modelData
        width: subjectList.width; height: 44
        Control {
          width: parent.width; height: 44
          label: "Study " + subjectRow.modelData
          color: Qt.alpha(root.ringColor, Calendar.Pomodoro.selectedSubject === subjectRow.modelData ? 0.22 : 0.05)
          border.width: Calendar.Pomodoro.selectedSubject === subjectRow.modelData ? 1 : 0
          border.color: Qt.alpha(root.ringColor, 0.6)
          onClicked: Calendar.Pomodoro.selectSubject(subjectRow.modelData)
          Rectangle {
            x: 9; anchors.verticalCenter: parent.verticalCenter
            width: 7; height: 7; radius: 3.5
            color: Calendar.Pomodoro.subjectColor(subjectRow.modelData)
            scale: Calendar.Pomodoro.selectedSubject === subjectRow.modelData ? 1.35 : 1
            Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
          }
          Text {
            x: 23; y: 4; width: parent.width - 32; height: 18
            elide: Text.ElideRight
            text: subjectRow.modelData; color: root.ink
            font.family: Shell.Theme.fontFamily; font.pixelSize: 12
          }
          Text {
            x: 23; y: 24; width: parent.width - 32; height: 16
            text: Calendar.Pomodoro.subjectTime(subjectRow.modelData)
            color: Qt.alpha(root.ink, 0.7); elide: Text.ElideRight
            font.family: Shell.Theme.plexFontFamily; font.pixelSize: 11
          }
        }
      }
      Text {
        anchors.centerIn: parent; visible: subjectList.count === 0
        text: "Add your first subject below"; color: Qt.alpha(root.ink, 0.6)
        font.family: Shell.Theme.fontFamily; font.pixelSize: 12
      }
    }
    Rectangle {
      y: parent.height - 36; width: parent.width - 48; height: 34; radius: 8
      color: Qt.alpha(root.ink, 0.06)
      border.width: subjectInput.activeFocus ? 1 : 0
      border.color: root.ringColor
      TextInput {
        id: subjectInput
        anchors.fill: parent; anchors.margins: 8
        color: root.ink; font.family: Shell.Theme.fontFamily; font.pixelSize: 12
        clip: true; maximumLength: 40; selectByMouse: true; activeFocusOnTab: true
        Accessible.name: "New study subject"
        onAccepted: if (Calendar.Pomodoro.addSubject(text)) text = ""
      }
      Text {
        anchors.fill: subjectInput; visible: subjectInput.text.length === 0
        text: "New subject…"; color: Qt.alpha(root.ink, 0.45)
        font: subjectInput.font
      }
    }
    Control {
      anchors.right: parent.right; y: parent.height - 36; width: 42; height: 34
      text: "+"; label: "Add study subject"
      interactive: subjectInput.text.trim().length > 0
      onClicked: if (Calendar.Pomodoro.addSubject(subjectInput.text)) subjectInput.text = ""
    }
  }
  TimerGrip {
    id: grip
    card: root
    windowPosition: root.windowPosition
    x: root.expanded ? 4 : root.width - width
    y: root.expanded ? 4 : 0
    width: 32
    height: root.expanded ? 36 : root.height
    onDropped: position => root.dropped(position)
  }

}
