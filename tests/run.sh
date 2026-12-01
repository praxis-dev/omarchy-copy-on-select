#!/usr/bin/env bash
# Runs the script against fake wl-paste and wl-copy that keep the two buffers
# in files.
set -euo pipefail

here=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/fake"

cat > "$tmp/fake/wl-paste" <<EOF
#!/usr/bin/env bash
file="$tmp/clipboard"
for arg in "\$@"; do
  case "\$arg" in
  --primary) file="$tmp/selection" ;;
  --watch) # one line per line written to the events pipe
    echo \$\$ > "$tmp/watcher"
    while read -r _; do echo; done < "$tmp/events"
    exit 0 ;;
  esac
done
[[ -e \$file ]] && cat "\$file"
EOF
cat > "$tmp/fake/wl-copy" <<EOF
#!/usr/bin/env bash
if [[ "\$*" == "--primary --clear" ]]; then rm -f "$tmp/selection"; exit 0; fi
cat > "$tmp/clipboard"
echo copy >> "$tmp/copies"
EOF
chmod +x "$tmp/fake/wl-paste" "$tmp/fake/wl-copy"
export PATH="$tmp/fake:$PATH"

run="$here/bin/copy-on-select"
copies() { if [[ -e "$tmp/copies" ]]; then wc -l < "$tmp/copies"; else echo 0; fi; }
check() { # label expected-clipboard expected-copies
  local got; got=$(cat "$tmp/clipboard" 2>/dev/null; printf x); got=${got%x}
  if [[ $got == "$2" && $(copies) == "$3" ]]; then
    echo "ok   $1"
  else
    echo "FAIL $1: clipboard '$got', $(copies) copies; expected '$2', $3"
    exit 1
  fi
}

"$run" --sync > /dev/null
check "nothing selected leaves the clipboard empty" "" 0

printf 'hello' > "$tmp/selection"
said=$("$run" --sync)
check "a selection is copied" "hello" 1
[[ $said == "copied 5" ]] || { echo "FAIL the copy was reported as '$said'"; exit 1; }
echo "ok   the copy is reported with its length"

"$run" --sync > /dev/null
check "the same selection is not copied twice" "hello" 1

printf 'explicit' > "$tmp/clipboard"
printf ' \n\t' > "$tmp/selection"
"$run" --sync > /dev/null
check "a blank selection keeps an explicit copy" "explicit" 1

printf 'line\n\n' > "$tmp/selection"
"$run" --sync > /dev/null
check "trailing line breaks are kept" $'line\n\n' 2

printf 'gone' > "$tmp/selection"
"$run" --sync --clear > /dev/null
check "with clearing on, the selection is still copied" "gone" 3
if [[ -e "$tmp/selection" ]]; then echo "FAIL the selection buffer was not emptied"; exit 1; fi
echo "ok   with clearing on, the selection buffer is emptied"

# Watch mode: a burst of changes gives one copy, a later change another.
mkfifo "$tmp/events"
export XDG_RUNTIME_DIR="$tmp"
COPY_ON_SELECT_SETTLE=0.2 "$run" --watch > "$tmp/said" &
main=$!
exec 3> "$tmp/events"
printf 'dragging' > "$tmp/selection"
echo >&3; echo >&3
printf 'dragged' > "$tmp/selection"
echo >&3
sleep 0.6
check "a burst of changes is copied once, at the end" "dragged" 4
printf 'next' > "$tmp/selection"
echo >&3
sleep 0.6
check "a later selection is copied" "next" 5
[[ $(cat "$tmp/said") == $'copied 7\ncopied 4' ]] || { echo "FAIL watch reported '$(cat "$tmp/said")'"; exit 1; }
echo "ok   watch reports each copy"

# Stopping the script stops the wl-paste it started.
watcher=$(cat "$tmp/watcher")
kill "$main"; wait "$main" 2>/dev/null || true
sleep 0.2
if kill -0 "$watcher" 2>/dev/null; then echo "FAIL wl-paste outlived the script"; kill "$watcher"; exit 1; fi
echo "ok   stopping the script stops its wl-paste"
exec 3>&-

echo "All passed."
