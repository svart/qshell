# Notifications

qshell is the session's notification daemon: it owns
`org.freedesktop.Notifications`. This is the most stateful part of the
shell. This page explains how a notification moves through it, and why.

## A notification and its popup are different things

When an app sends a notification, `services/Notifications.qml` tracks it
until one of three things happens: the user dismisses it, the app
closes it, or the app's own expiry ends it. The center lists every
tracked notification.

A popup is only a temporary view of a tracked notification. When the
popup times out, or the user hides it with a right click, the popup goes
away and the notification stays in the center. Nothing is lost silently.
Closing a popup with × or swiping it away is a deliberate dismissal: the
notification ends and does not show in the center. The one exception: a notification the app marks
*transient* ends when its popup goes, as the app asked.

That split explains the rules:

- No popup while the center is open: the user already sees the list.
- No popup under Do Not Disturb, except for critical ones: the
  notification is still tracked and counted on the bell.
- Critical notifications have no timeout: they stay until dismissed.
- Older popups beyond the limit hide; their notifications stay.

## Why cards show a snapshot

Quickshell destroys a notification object the moment it is dismissed or
closed. A card may still be on screen, sliding out, at that moment. If
the card read the live object, it would read `null` halfway through its
animation. So each card renders from a snapshot of the notification's
fields (`lib/notify.js`), and popups are found by id, not by object.

The popup list is a `ListModel`, not a JavaScript array. A `ListModel`
changes one row at a time, so the other cards, and their timers, survive
when one card comes or goes. An array model rebuilt every card on each
change and restarted all timers.

## Popups never take keyboard focus on arrival

niri gives keyboard focus to a layer surface that maps in *on-demand*
mode. The popup window maps each time the first popup shows, so in that
mode every notification took focus from the window in use. The popup
window therefore maps with no keyboard focus and switches to on-demand
300 ms later, once per map (`modules/NotificationPopups.qml`). The
switch does not move focus; a click in the reply field does.

## A click brings the app to the front

A click on a card should show the app that sent it. The app cannot do
that alone on niri. A window that is already mapped gets focus only
with an xdg-activation token, and the token has to come from the
notification server: it must ask niri for one with the click's input
event and send it to the app (`ActivationToken`) before `ActionInvoked`.
Quickshell 0.3.2 lists that signal but never sends it. Without a token,
niri ignores the app's request: no focus, no urgent mark. An app hidden
in the tray is the exception: it maps a new window, and niri focuses new
windows.

So qshell focuses the window itself, through niri IPC
(`Services.Notifications.activate`). It finds the window by the
notification's `desktop-entry` hint, then its icon name, then its app
name, each compared with niri's `app_id` (`appWindow` in
`lib/notify.js`). Of several windows it takes the one used last
(niri's `focus_timestamp`). This also makes a click useful for
notifications without a default action, and for history entries after
a restart. It was checked with a test app that logs every signal
(`~/work/temp/notiprobe`, its `docs/test-matrix.md`).

## A swiped card keeps the pointer

A two-finger touchpad swipe sends scroll events to the surface under
the pointer, and the pointer does not move. If the area that takes
input moved with the card, the card slid out from under the pointer:
niri sent a pointer leave and the rest of the swipe went to the window
below, so a swipe often stopped short and the card sprang back. So each
card has two regions: the moving one for blur, and one where the card
rests for input (`components/NotificationCard.qml`). A mouse drag does
not need this: the pressed button keeps the pointer.

The popup window also never resizes: it is as tall as the screen, and
only the cards take input and blur. A card with buttons or a reply
field grows on hover; the window no longer changes with it.

## History across restarts

The center's list and Do Not Disturb are saved to
`$XDG_STATE_HOME/qshell/notifications.json`, 500 ms after any change.
Some choices in this:

- **Nothing is saved before the file is read.** Otherwise a fresh start
  would write an empty list over the history.
- **Restored entries are read-only.** After a restart the app that sent a
  notification may be gone, so its actions and reply cannot work. Old
  entries show without buttons; they can only be dismissed.
- **Hot reload keeps live notifications.** Quickshell hands kept
  notifications back after a reload. They are matched against the file so
  they do not show twice.
- **Privacy.** Notifications carry private text. The file sits outside
  the repo, in a folder with mode 700, holds at most 200 entries, and is
  written atomically. Images held only in memory are not saved.

## Body text is sanitized

Notification bodies may contain markup. `lib/notify.js` keeps bold,
italic, underline, line breaks and links with `http`, `https` or `mailto`
targets; it drops every other tag (keeping its text), every attribute,
and `<img>`, so a notification cannot load remote content or run a custom URL
scheme by being shown.

## Related

- [User interface: notifications](../reference/ui.md#notifications):
  every click and swipe.
- [How to fix: notifications do not show](../how-to/troubleshoot.md#notifications-do-not-show)
