# Copy on select for Omarchy

Selected text goes to the clipboard as soon as you select it, in every app, so
Ctrl+V pastes what you last highlighted. A bar icon turns it on and off, and a
short message under the icon confirms each copy.

![The bar icon with the message "Copied 19 characters" under it](preview.png)

- An explicit copy or cut, from a right-click menu or a key combination, sets
  the clipboard as usual and stays there until the next selection.
- A drag or Shift+arrows is copied once, when the selection has stopped
  changing for 0.3 seconds.
- An empty selection, or one of only spaces and line breaks, never replaces
  the clipboard.
- The message stays for 1.2 seconds, takes no focus and lets clicks through.
- Each selection also lands in the clipboard history, like any other copy.

## Install

```bash
omarchy plugin add https://github.com/praxis-dev/omarchy-copy-on-select --enable
```

Needs Omarchy 4 with its shell on Hyprland, and `wl-clipboard`, which Omarchy
ships.

Hyprland must have middle-click paste on, which is its default. With
`misc.middle_click_paste` off it drops every selection an app announces, and
there is nothing to copy:

```lua
hl.config({ misc = { middle_click_paste = true } })
```

## Use

- Click the icon: a panel with the on/off switch. Enter flips it.
- Right-click the icon: on or off at once. The icon is dim while it is off.

```bash
omarchy-shell praxis-dev.copy-on-select flip    # on or off, for a keybinding
omarchy-shell praxis-dev.copy-on-select on
omarchy-shell praxis-dev.copy-on-select off
omarchy-shell praxis-dev.copy-on-select state   # as JSON
```

## Settings

In the bar's widget settings, or with `omarchy bar set praxis-dev.copy-on-select <key> <value> --json`:

| Key | Default | Meaning |
|-----|---------|---------|
| `enabled` | `true` | The switch |
| `showMessage` | `true` | Show the message at each copy |
| `emptySelection` | `false` | No middle-click paste, see below |

### Without middle-click paste

`emptySelection` empties the selection buffer right after each copy, so a
middle click, or a three-finger tap on a touchpad, has nothing to paste.

The cost: GTK apps remove the highlight when the buffer is emptied, so there
the text is unselected 0.3 seconds after you select it. It is on the clipboard
by then, but typing over the selection or pressing Delete no longer works in
those apps.

## Remove

```bash
omarchy plugin remove praxis-dev.copy-on-select
```

## How it works

While it is on, the plugin runs `bin/copy-on-select --watch`, which follows
the selection with `wl-paste --primary --watch` and hands each new one to
`wl-copy`. The script prints only the length of what it copied; the text
itself is never logged, stored or sent anywhere.

## Develop

```bash
tests/run.sh && omarchy plugin validate .
```

## License

MIT
