# Copy on select (Omarchy plugin `praxis-dev.copy-on-select`)

Public, open source. Keep personal details out of code, tests, commits and the
preview image.

- `Widget.qml`: the bar icon, the panel with the switch, the message; runs the
  script while the feature is on
- `bin/copy-on-select`: follows the selection and copies it; prints
  `copied <characters>` per copy; tested with `tests/run.sh` against fake
  `wl-paste` and `wl-copy`
- `i18n/`: every user-facing string

## Rules

- Hyprland drops app selections when `misc.middle_click_paste` is off; the
  feature needs it on.
- The message is a `PopupWindow` of its own, not a `PopupCard`: a `PopupCard`
  registers with the bar and would close whatever panel is open.
- The script never prints or stores the selected text, only its length.
- The script must stop the `wl-paste` it started when it is stopped.
- Every `Text` sets `textFormat: Text.PlainText`.
- The switch is the `enabled` widget setting, written with `omarchy bar set`.
- Never edit `/usr/share/omarchy`.

## Checks

```bash
tests/run.sh && omarchy plugin validate .
omarchy-shell praxis-dev.copy-on-select message 42   # show the message
omarchy-shell praxis-dev.copy-on-select state
```

`omarchy plugin validate` rejects the symlink in `~/.config/omarchy/plugins`;
run it on this folder.
