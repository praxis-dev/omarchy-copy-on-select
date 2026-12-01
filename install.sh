#!/usr/bin/env bash
# Install or remove copy-on-select for the current user.
#   ./install.sh                     install and start
#   ./install.sh --no-middle-paste   same, and a middle click pastes nothing
#   ./install.sh --remove            stop and remove
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
bin="$HOME/.local/bin/copy-on-select"
units="$HOME/.config/systemd/user"

if [[ "${1:-}" == "--remove" ]]; then
  systemctl --user disable --now copy-on-select.service 2>/dev/null || true
  rm -f "$bin" "$units/copy-on-select.service"
  rm -rf "$units/copy-on-select.service.d"
  systemctl --user daemon-reload
  echo "Removed."
  exit 0
fi

mkdir -p "$(dirname "$bin")" "$units"
ln -sfn "$here/bin/copy-on-select" "$bin"
ln -sfn "$here/systemd/copy-on-select.service" "$units/copy-on-select.service"
rm -rf "$units/copy-on-select.service.d"
if [[ "${1:-}" == "--no-middle-paste" ]]; then
  mkdir -p "$units/copy-on-select.service.d"
  printf '[Service]\nEnvironment=COPY_ON_SELECT_CLEAR=1\n' > "$units/copy-on-select.service.d/no-middle-paste.conf"
fi
systemctl --user daemon-reload
systemctl --user enable copy-on-select.service
systemctl --user restart copy-on-select.service
if command -v hyprctl >/dev/null && hyprctl getoption misc:middle_click_paste 2>/dev/null | grep -q 'bool: false'; then
  echo "Warning: Hyprland has misc.middle_click_paste off, so it drops every selection"
  echo "and nothing will be copied. Turn it on; see the README."
fi
echo "Installed."
