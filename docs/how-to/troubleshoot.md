# How to fix common problems

Start with the log: `journalctl --user -u qshell -f`.

## Two bars stack at the top

A `make run` instance is still open. Stop it with Ctrl-C.

## Notifications do not show

Check that qshell owns `org.freedesktop.Notifications`:

```sh
busctl --user status org.freedesktop.Notifications   # the process should be qs
```

Only one notification daemon can run per session. If another program
holds the name, qshell gets no notifications.

Also check that Do Not Disturb is off (the bell is crossed out) and that
the center is closed: while it is open, new notifications go straight to
the list.

## Surfaces are not frosted, or the overview backdrop covers the wallpaper

The niri layer rules are missing. Add them:
[How to configure niri](configure-niri.md#turn-on-blur-and-the-overview-backdrop).

## The OSD does not show

The OSD shows only when called over IPC, after a key bind. Changes from
the control center or apps show nothing, by design. Check that the niri
bind ends in `&& qs -c qshell ipc call osd volume`.

## The power mode buttons are dimmed

In the control center, hover over a dimmed button in the Performance row.
If it says "Power helper required", install the helper with this command.

```sh
sudo make install-power-helper
```

Performance and "Charge to 100%" are also off on battery: the helper
refuses them.

## A new Wi-Fi network opens iwgtk

Known and open networks connect from the control center. A network that
needs a passphrase or enterprise setup opens iwgtk, which has a password
dialog.

## Bluetooth pairing shows no PIN dialog

Quickshell has no Bluetooth agent. Keep blueman running; its agent shows
the PIN and passkey prompts.

## `make lint` passes code that is clearly wrong

`/usr/bin/qmllint` is Qt 5 and passes everything. Use `make lint`, which
calls the Qt 6 tool in `/usr/lib/qt6/bin`.

## A change to the repo broke the running shell

The service loads from the repo. Revert the file (`git checkout -- <file>`)
and the shell reloads. If it crashed, `systemctl --user restart qshell`.
Next time use a [scratch copy](develop-and-test.md#test-a-risky-change-in-a-scratch-copy).
Volume, brightness and lock keys keep working without the shell.

A hot reload cannot add a type: a new file in `components/` or `modules/`,
or a new inline `component`, gives "X is not a type" in
`journalctl --user -u qshell` while a fresh `qs -p` loads fine. The shell
keeps the old version; `systemctl --user restart qshell` loads the new one.

## The lock screen does not unlock, or shows nothing

If the lock process dies, swaylock (black) takes over: unlock there. If
the screen stays empty, switch to a text console (Ctrl+Alt+F2), log in,
and start the fallback:

```sh
systemctl --user start qshell-lock-fallback.service
```

Switch back (Ctrl+Alt+F1 or the console niri runs on) and unlock in
swaylock. The lock process log: `journalctl --user -u qshell-lock`.

## "Too many attempts" on the lock screen

pam_faillock locked the account after `deny` wrong passwords
(`/etc/security/faillock.conf`); the lock screen shows the wait. The
tally file belongs to you, so from another console:

```sh
faillock --user "$USER"          # the failures that count
faillock --user "$USER" --reset  # clear them
```

