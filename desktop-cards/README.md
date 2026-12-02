# Desktop cards

A small, independently launchable Quickshell configuration pinned to HDMI-A-1.

The configuration is organized in layers so new cards can be added without
putting data, layout, and visual tokens in the root shell:

- `shell.qml` is the entry point and only composes the windows.
- `cards/` contains independent card surfaces: profile, clock, media, system,
  TokenGarden, calendar, AI usage, GitHub, Notes, timetable, and their host windows.
- `components/` contains reusable visual pieces such as `CardFrame.qml`.
- `core/` contains shared visual tokens in `Theme.qml`.
- `services/` owns polling, subprocesses, refresh actions, and JSON state.
- `scripts/` contains the small external data readers and synchronizers.
- `layout.json` records the intended top-level card placement.
- `schedule.json` contains the local weekly timetable. Edit it and click ↻ on
  the timetable card to reload. Days use Monday = 1 through Sunday = 7;
  `start` and `end` are lesson numbers. `winterWeek1Monday` determines the
  displayed winter-term week number.

Current cards:

- restrained clock/date card
- left profile card with avatar and session status
- separate MPRIS media card
- CPU, memory, and battery ring meters
- a left-bottom stack with Notes (live homework plus local notes) above the timetable
- a right-side stack with calendar, usage, media, system, and other cards
- a bottom-right grade card with cached GPA, major GPA, credits, and monitor controls
- a bottom-right attendance card with monitor status, recent events, and controls

No Hyprland autostart entry is enabled. Once Quickshell is installed, start it
with:

```sh
qs -c desktop-cards
```

Stop the test instance from the terminal with `Ctrl+C`. The cards use the
bottom layer, so normal windows cover them; they do not reserve screen space.
Metrics are sampled by `metrics.py` every four seconds. `playerctl` is already
used when available; a missing player or battery is displayed gracefully.
The profile card uses the local Chrome profile image as its avatar. Lock and
power controls are intentionally not part of the current configuration.

The timetable was transcribed from the supplied screenshot and adjusted for
the current winter term: Monday lessons 2–5 combine the two experiment names,
and the Wednesday afternoon experiment is omitted. The screenshot does not
include date ranges or alternating-week rules, so entries repeat each week
until `schedule.json` is updated.

The Notes card fetches unfinished homework from
`/data/Apps/ZJU-live-better/courses.zju/reliableTodolist.js --json --courses-only` on startup,
every 30 minutes, and when ↻ is clicked. It uses that project's `.env` for
ZJU credentials. Homework entries open their source page;
local notes remain editable below them. The integration requires the project's
Node dependencies (`pnpm install`).

Codex usage is read live from
`codex app-server` (`account/rateLimits/read`) and falls back to local session
records when the app server is unavailable. Click the ↻ in the Codex card's
top-right corner to refresh it immediately; otherwise it refreshes every 15
minutes. Notes are stored in `notes.json` and can be edited directly in the
card. The GitHub card and service are retained in the tree but are temporarily
disabled. Claude shows its local configuration state when no quota source has
been configured.

The grade card reads cached results from
`/data/Apps/ZJU-live-better/state/grades.json`. The grade monitor refreshes
these values after each check. Its button enables/starts or disables/stops only the
`zju-grade-monitor.service` user unit; the QQ3 and SnowLuma connection services
remain available. Starting the monitor triggers an immediate check.

Attendance is no longer shown or controlled by a desktop card. Attendance is
now controlled through the `/data/Apps/ZJU-multi-account` QQ bot, including
course schedules and start/stop operations.

The separate `/data/Apps/ZJU-multi-account` application provides QQ control
for multiple accounts; this card continues to display the existing main
account's attendance service.
