# Pomodoro Timer for Niri and Quickshell
<img width="256" height="533" alt="image" src="https://github.com/user-attachments/assets/3444af36-db3b-4b3c-a4b3-dbbac6b70bf9" />
<img width="256" height="533" alt="image" src="https://github.com/user-attachments/assets/a078e552-4237-4535-b95f-6db5f2aaf2f3" />
<img width="256" height="533" alt="image" src="https://github.com/user-attachments/assets/9d725b59-a413-43ca-bc6b-f2e7ef3870c2" />

A Pond shell Pomodoro timer designed for the Niri Wayland compositor and
Quickshell desktop environment.

A lightweight Pomodoro timer that breaks work into focused sessions followed by
short rests, while keeping a record of focus time and completed sessions.

## Features

- Focus and rest modes with a circular countdown.
- Configurable focus, short-break, and long-break durations.
- Persistent active-time tracking and focus totals.
- Subject selection that is remembered between sessions.
- Day-by-day focus history, including sessions split at midnight.
- Days view for reviewing recent progress.
- Social-media distraction tracking based on focused browser-window titles.
- Animated transitions and color changes for the current timer state.

## How to use

1. Open Pomodoro from the Pond shell.
2. Choose a subject and set the session durations if needed.
3. Press **Start** to begin focusing.
4. When the countdown ends, switch to the suggested break, then start the
   next focus session.
5. Open the history or Days view to review your focus totals.

The timer records focused time; break periods are not included in focus totals.

## Suggested workflow

Use a focus session for one clearly defined task. During a break, step away from
the task before starting the next session. After four focus sessions, take a
longer break if the configured schedule includes one.

## Browser distraction tracking

When browser integration is enabled, the timer can identify likely social-media
distractions from the title of the focused browser window. This is title-based
and may not detect unusual titles or pages whose titles do not identify the
site.

## Configuration

Configure the focus, short-break, and long-break durations from the timer’s
settings. If browser integration is enabled, it can be configured or disabled
from the application settings.

## Privacy

- Timer history is stored locally by default.
- No personal files, drive contents, or account data are required.
- Browser distraction tracking is optional and uses only the focused
  browser-window title when enabled.

## Notes

- Focus totals exclude breaks.
- History is based on the local timer state and is not cloud-synced by default.
- Browser distraction detection depends on the focused-window title and may
  require the browser integration to be installed and running.
