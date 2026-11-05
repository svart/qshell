# Tasks: qshell

Plan and rules for settings: [plan.md](plan.md). Spec:
[docs/SPEC.md](../docs/SPEC.md). Done tasks 1–27: git history
(`git show d5f639d:tasks/todo.md`).

Every task also meets the standing bar: `make check` clean, behavior
checked on the laptop, docs updated (the "Keep the docs true" table in
[docs/README.md](../docs/README.md)). Remove a task from this file when
it is done; the commit is the record.

## Waiting for a user check

- [ ] Task 26: network speed in system activity matches `nload` or a
  download.
- [ ] Task 27: toggle the light/dark tile, `systemctl --user restart
  qshell`, the mode stays.

## Fit this laptop

- [ ] **Task 28: CPU temperature from the package sensor** (S)
  - Now: `thermal_zone0`, which is `acpitz` on this ThinkPad: smoothed by
    the firmware, slow; zone numbers can change between kernels.
  - Acceptance:
    - [ ] `services/Temperature.qml` reads the zone whose `type` is
      `x86_pkg_temp`; zone 0 if none has it. Choice logic in `lib/`,
      tested.
    - [ ] Critical threshold raised with the sensor change (75 °C fires
      in every build on the package sensor). Proposed: 90 °C. User
      decision.
    - [ ] Graph and bar value match `sensors` (coretemp "Package id 0").
  - Files: `services/Temperature.qml`, `lib/proc.js`, `tests/tst_proc.qml`,
    docs/reference/ui.md

- [ ] **Task 29: Low-battery warning** (S)
  - Now: `Battery.level` (warning 20 %, critical 10 %) is computed, but
    no module reads it: nothing warns at 10 %. `good: 95` cannot be
    reached with TLP's stop threshold at 80 %.
  - Acceptance:
    - [ ] On battery, a notification once when the level enters warning
      and once at critical (critical urgency, stays). Not repeated until
      AC is plugged in or the level goes back up. With
      `QSHELL_NOTIFICATIONS=0` only the bar color warns.
    - [ ] The battery icon or value shows the warning/critical color.
    - [ ] `good` removed (or set to 80) after checking it has no reader.
  - Files: `services/Battery.qml`, `lib/battery.js`, a module, tests

- [ ] **Task 30: Keep-awake tile** (S)
  - Needs: Task 31's decision (an idle daemon); without one, keep-awake
    has nothing to block.
  - Acceptance:
    - [ ] Check that Quickshell 0.3.2 has `IdleInhibitor`
      (`Quickshell.Wayland`).
    - [ ] Control center tile: on = the session does not go idle. Not
      saved: off after restart.
  - Files: a service, `modules/ControlCenter.qml`, docs/reference/ui.md

- [ ] **Task 31: Idle lock and screen off (outside the repo)** (S)
  - Now: no idle daemon runs; the screen never locks, blanks or
    suspends by itself.
  - Acceptance:
    - [ ] Ask first (changes `~/work/dots` and a user service).
    - [ ] swayidle (or hypridle) as a systemd user unit, not in the
      shell: lock must work when qshell is down. Same `swaylock` command
      as the niri bind.
    - [ ] docs/how-to/configure-niri.md mentions it.

- [ ] **Task 32: Popups, OSD and polkit on the focused output** (S)
  - Now: `NotificationPopups`, `Osd`, `PolkitDialog` and the center sheet
    use `Quickshell.screens[0]`; with an external monitor the order is
    not fixed.
  - Acceptance:
    - [ ] They follow niri's focused output (from the `Niri` service);
      `screens[0]` if it is unknown.
    - [ ] Checked with an external monitor plugged in.
  - Files: `services/Niri.qml`, the four modules

## Small config file

- [ ] **Task 33: `~/.config/qshell/config.json`** (M)
  - Acceptance:
    - [ ] `Config.qml` singleton: reads the file with `FileView`
      (`watchChanges`, text in `onLoaded`); `QSHELL_CONFIG=<path>`
      overrides the path (for `make run`). Defaults in code.
    - [ ] `lib/config.js` merges the file over the defaults; unknown keys
      and wrong types are logged and ignored. Tested.
    - [ ] First keys: extra time zones (`services/Time.qml`; zones without
      DST only), thresholds for temperature, disk and battery.
    - [ ] docs/reference/configuration.md: every key, default, example.

## Small, no task needed

- `swaylock -f -c 000000` is written in `services/Session.qml` and in the
  niri bind. Add a comment in `Session.qml` that names the bind.
- Option (user decision): the light/dark tile also sets
  `org.gnome.desktop.interface color-scheme`, so GTK apps follow the
  shell. Now `color-scheme` is `'default'` (light) while the shell is
  dark. This changes something outside the shell.
