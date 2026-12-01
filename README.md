# copy-on-select

Selected text goes to the clipboard as soon as you select it, in every app, so
Ctrl+V pastes what you last highlighted. Made for Omarchy; works on any
Hyprland or wlroots desktop with `wl-clipboard`.

- An explicit copy or cut, from a right-click menu or a key combination, sets
  the clipboard as usual and stays there until the next selection.
- A drag or Shift+arrows is copied once, when the selection has stopped
  changing for 0.3 seconds.
- An empty selection, or one of only spaces and line breaks, never replaces
  the clipboard.
- Each selection also lands in the clipboard history, like any other copy.

## Install

```sh
git clone https://github.com/praxis-dev/omarchy-copy-on-select
cd omarchy-copy-on-select
./install.sh                     # link the script and unit, start the service
./install.sh --no-middle-paste   # same, and a middle click pastes nothing
./install.sh --remove            # stop and remove
```

Needs `wl-clipboard` and a systemd user session.

Hyprland must have middle-click paste on, which is its default. With
`misc.middle_click_paste` off it drops every selection an app announces, and
there is nothing to copy:

```lua
hl.config({ misc = { middle_click_paste = true } })
```

## Without middle-click paste

`--no-middle-paste` empties the selection buffer right after each copy, so a
middle click, or a three-finger tap on a touchpad, has nothing to paste.

The cost: GTK apps remove the highlight when the buffer is emptied, so there
the text is unselected 0.3 seconds after you select it. It is on the clipboard
by then, but typing over the selection or pressing Delete no longer works in
those apps.

## Settings

Environment variables of the service (`systemctl --user edit copy-on-select`):

| Variable | Default | Meaning |
|----------|---------|---------|
| `COPY_ON_SELECT_SETTLE` | `0.3` | Seconds a selection must stay unchanged before it is copied |
| `COPY_ON_SELECT_CLEAR` | `0` | `1` empties the selection buffer after each copy |

## Test

```sh
tests/run.sh
```

## License

MIT
