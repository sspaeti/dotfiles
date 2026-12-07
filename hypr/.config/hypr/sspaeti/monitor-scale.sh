#!/bin/bash
# Pin / reset the monitor scales used by ~/.config/hypr/monitors.lua.
#
#   up     step the FOCUSED monitor's scale one preset up, then apply
#   down   ... and down
#   pin    read the CURRENT live scales, write them into monitors.lua, reload
#   reset  put all scales back to their defaults (no reload -- the caller does it)
#          Samsung 2 (5K: integer scale = pixel-perfect), Dell 1.6, laptop 1.6
#
# WHY up/down INSTEAD OF `omarchy-hyprland-monitor-scaling up`?
# Because that command applies the new scale with `position = "auto"`:
#   hyprctl eval 'hl.monitor({ output = <focused>, ... position = "auto", scale = N })'
# `auto` makes Hyprland RE-PLACE the monitor, which shoves the external to the
# right of the laptop -- so the laptop lands on the LEFT and the office/home
# arrangement is destroyed on every scale step. Pinning afterwards only repairs
# it; the next scale change breaks it again.
# Stepping the literal here instead means monitors.lua recomputes every position
# from the new scale on reload, so the arrangement survives. One file write, one
# reload, no broken intermediate state, `position = auto` never happens.
#
# WHY REWRITE monitors.lua INSTEAD OF LAYERING AN OVERRIDE ON TOP?
# Because omarchy-hyprland-monitor-clamshell TEXT-PARSES monitors.lua for the
# internal monitor's scale and re-asserts it with `hyprctl eval` after every
# monitor event and on a 2s poll while docked. An override layered somewhere
# else would be silently reverted a couple of seconds later. Writing the literal
# keeps Omarchy's own machinery in agreement with us instead of racing it.
#
# monitors.lua derives every position from these two numbers, so pinning a new
# scale keeps the monitors flush rather than stranding the laptop off to the
# side -- which is what plain `omarchy-hyprland-monitor-scaling` does, since it
# re-places the monitor at `position = auto`.

set -euo pipefail

MONITORS_LUA="$HOME/.config/hypr/monitors.lua"
DEFAULT_SAMSUNG_SCALE=2
DEFAULT_DELL_SCALE=1.6
DEFAULT_LAPTOP_SCALE=1.6

# Which literal in monitors.lua governs an external, by its EDID model string.
SAMSUNG_MATCH='LS27H80xEF'
DELL_MATCH='S2725QC'

[[ -f $MONITORS_LUA ]] || {
  echo "not found: $MONITORS_LUA" >&2
  exit 1
}

# Rewrite `local <name> = <number>` in place. --follow-symlinks matters: these
# dotfiles are stowed, and plain `sed -i` would replace a symlink with a file.
set_scale() {
  local name="$1" value="$2"
  sed -i --follow-symlinks -E \
    "s|^local ${name} = [0-9]+(\.[0-9]+)?$|local ${name} = ${value}|" \
    "$MONITORS_LUA"
}

read_scale() {
  sed -nE "s|^local $1 = ([0-9]+(\.[0-9]+)?)$|\1|p" "$MONITORS_LUA" | head -1
}

# Hyprland only accepts scales where the mode divides into whole logical pixels
# (in 1/120 steps); an unclean one is auto-corrected AND raises a config error.
# Presets are therefore filtered per target against the panel's native mode in
# step_scale() (same gcd rule as omarchy-hyprland-monitor-scaling's clean_scale):
#   5K Samsung 5120x2880: 3 is unclean (1706.67 logical px), the rest are fine
#   4K Dell    3840x2160: all clean
#   Tuxedo     2880x1800: all clean
SCALES=(1 1.25 1.6 2 2.5 3 4)

# Sticky target for repeated presses.
# Scaling the external changes its LOGICAL width (2400 -> 1920 at 1.6 -> 2), so
# the laptop slides left to stay flush and the cursor can end up on the laptop.
# Hyprland then reports the laptop as focused, and the next press would scale the
# wrong monitor. Within this window, keep adjusting whatever we adjusted last.
STICKY="${XDG_RUNTIME_DIR:-/tmp}/monitor-scale-target"
STICKY_WINDOW=5

sticky_target() {
  [[ -f $STICKY ]] || return 1
  local age=$(($(date +%s) - $(stat -c %Y "$STICKY" 2>/dev/null || echo 0)))
  ((age >= 0 && age <= STICKY_WINDOW)) || return 1
  local t
  t=$(<"$STICKY")
  [[ $t == samsung_scale || $t == dell_scale || $t == laptop_scale ]] || return 1
  printf '%s\n' "$t"
}

# Which literal governs the focused monitor: laptop_scale, samsung_scale,
# dell_scale, or neither.
# "neither" means an unknown external (a projector, a colleague's screen) -- it
# is driven by the catch-all rule, has no profile geometry to protect, so we let
# Omarchy handle it live instead.
focused_target() {
  local focused desc
  focused=$(hyprctl monitors -j | jq -r '[.[] | select(.focused == true)][0] | .name // empty')
  [[ -n $focused ]] || return 1

  if [[ $focused =~ ^(eDP|LVDS|DSI)- ]]; then
    echo laptop_scale
    return 0
  fi

  desc=$(hyprctl monitors -j | jq -r --arg n "$focused" '.[] | select(.name == $n) | .description')
  # The home Samsung and the work Dell are the only externals the profiles lay out.
  ext_target_for_desc "$desc" && return 0

  return 2
}

# Map a monitor description to its scale literal (externals only).
ext_target_for_desc() {
  case "$1" in
  *"$SAMSUNG_MATCH"*) echo samsung_scale ;;
  *"$DELL_MATCH"*) echo dell_scale ;;
  *) return 2 ;;
  esac
}

# Native pixel size of the monitor a scale literal governs: "W H".
target_dims() {
  local sel
  case "$1" in
  laptop_scale) sel='(.name | test("^(eDP|LVDS|DSI)-"))' ;;
  samsung_scale) sel="(.description | contains(\"$SAMSUNG_MATCH\"))" ;;
  dell_scale) sel="(.description | contains(\"$DELL_MATCH\"))" ;;
  *) return 1 ;;
  esac
  hyprctl monitors all -j | jq -r "[.[] | select($sel and .disabled != true)][0] | \"\\(.width) \\(.height)\""
}

# Nearest preset to $1, stepped by $2 (up|down), clamped at both ends.
# Only presets that are clean for the $3x$4 mode are considered.
step_scale() {
  awk -v cur="$1" -v dir="$2" -v w="${3:-0}" -v h="${4:-0}" -v list="${SCALES[*]}" '
    function gcd(a, b, t) { while (b) { t = a % b; a = b; b = t } return a }
    BEGIN {
      g = (w > 0 && h > 0) ? gcd(w * 120, h * 120) : 0
      m = split(list, all, " ")
      n = 0
      for (i = 1; i <= m; i++) {
        k = int(all[i] * 120 + 0.5)
        if (g == 0 || g % k == 0) s[++n] = all[i]
      }
      best = 1; bd = 1e9
      for (i = 1; i <= n; i++) {
        d = cur - s[i]; if (d < 0) d = -d
        if (d < bd) { bd = d; best = i }
      }
      i = (dir == "up") ? best + 1 : best - 1
      if (i < 1) i = 1
      if (i > n) i = n
      print s[i]
    }'
}

case "${1:-}" in
up | down)
  # `set -e` would abort on a non-zero return, and `if ! f` would clobber the
  # exit code with the negation -- so capture it explicitly.
  rc=0
  if target=$(sticky_target); then
    rc=0
  else
    target=$(focused_target) || rc=$?
  fi

  if ((rc == 2)); then
    # Unknown external: no profile geometry at stake, use Omarchy's live path.
    exec omarchy-hyprland-monitor-scaling "$1"
  fi
  if ((rc != 0)) || [[ -z $target ]]; then
    notify-send "Monitor Setup" "No focused monitor"
    exit 1
  fi

  current=$(read_scale "$target")
  read -r dim_w dim_h < <(target_dims "$target")
  new=$(step_scale "$current" "$1" "${dim_w:-0}" "${dim_h:-0}")

  if [[ $new == "$current" ]]; then
    notify-send "Monitor Setup" "Scale already at the $([[ $1 == up ]] && echo max || echo min) ($current)"
    exit 0
  fi

  set_scale "$target" "$new"
  printf '%s' "$target" >"$STICKY"
  hyprctl reload >/dev/null
  notify-send "Monitor Setup" "Scale ${target%_scale}: $current -> $new"
  ;;

pin)
  # Internal panel -> laptop_scale; each known external -> its own literal.
  # `monitors all` so a disabled panel is still visible; mirrors are excluded by
  # taking only enabled outputs. Unknown externals are not pinned.
  monitors=$(hyprctl monitors all -j)

  laptop_new=$(jq -r '
    [.[] | select((.name | test("^(eDP|LVDS|DSI)-")) and .disabled != true) | .scale][0] // empty
  ' <<<"$monitors")

  changed=()
  if [[ -n $laptop_new ]]; then
    set_scale laptop_scale "$laptop_new"
    changed+=("laptop $laptop_new")
  fi
  while IFS=$'\t' read -r desc scale; do
    [[ -n $desc ]] || continue
    if t=$(ext_target_for_desc "$desc"); then
      set_scale "$t" "$scale"
      changed+=("${t%_scale} $scale")
    fi
  done < <(jq -r '
    .[] | select((.name | test("^(eDP|LVDS|DSI)-") | not) and .disabled != true)
    | "\(.description)\t\(.scale)"
  ' <<<"$monitors")

  if ((${#changed[@]} == 0)); then
    notify-send "Monitor Setup" "Nothing to pin -- no enabled monitor found"
    exit 1
  fi

  hyprctl reload >/dev/null
  notify-send "Monitor Setup" "PINNED: ${changed[*]}"
  ;;

absorb)
  # The Omarchy display panel (omarchy-hyprland-monitor-scaling <n>) persists a
  # scale by inserting `hl.monitor({ output = "<port>", ... scale = N })` after
  # the catch-all. The profiles override that line (so the panel "snaps back"),
  # and the clamshell watcher would force eDP-1 to it at `position = auto`.
  # Fold each such rule into its *_scale literal and delete it, in ONE write, so
  # a panel click behaves exactly like `up`/`down`. Called detached from
  # monitors.lua on load; unknown externals (projectors) keep their rule.
  exec 9>"${XDG_RUNTIME_DIR:-/tmp}/monitor-scale-absorb.lock"
  flock -w 5 9 || exit 0
  rule_re='^hl\.monitor\(\{ output = "([^"]+)",.* scale = ([0-9]+(\.[0-9]+)?) \}\)[[:space:]]*$'
  monitors=$(hyprctl monitors all -j)
  target_file=$(readlink -f "$MONITORS_LUA")
  tmp=$(mktemp "$target_file.XXXXXX")
  changed=()
  while IFS= read -r line || [[ -n $line ]]; do
    if [[ $line =~ $rule_re ]]; then
      port=${BASH_REMATCH[1]} value=${BASH_REMATCH[2]} t=""
      if [[ $port =~ ^(eDP|LVDS|DSI)- ]]; then
        t=laptop_scale
      else
        desc=$(jq -r --arg n "$port" '.[] | select(.name == $n) | .description' <<<"$monitors")
        t=$(ext_target_for_desc "$desc") || t=""
      fi
      if [[ -n $t ]]; then
        changed+=("$t=$value")
        continue # drop the inserted rule
      fi
    fi
    printf '%s\n' "$line"
  done <"$target_file" >"$tmp"

  if ((${#changed[@]} == 0)); then
    rm -f "$tmp"
    exit 0
  fi
  summary=()
  for kv in "${changed[@]}"; do
    name=${kv%%=*} value=${kv#*=}
    sed -i -E "s|^local ${name} = [0-9]+(\.[0-9]+)?$|local ${name} = ${value}|" "$tmp"
    summary+=("${name%_scale} $value")
  done
  chmod --reference="$target_file" "$tmp"
  mv "$tmp" "$target_file"
  rm -f "$STICKY"
  hyprctl reload >/dev/null
  notify-send "Monitor Setup" "Scale (from panel): ${summary[*]}"
  ;;

reset)
  set_scale laptop_scale "$DEFAULT_LAPTOP_SCALE"
  set_scale samsung_scale "$DEFAULT_SAMSUNG_SCALE"
  set_scale dell_scale "$DEFAULT_DELL_SCALE"
  rm -f "$STICKY"
  ;;

show | "")
  printf 'samsung_scale %s\ndell_scale    %s\nlaptop_scale  %s\n' \
    "$(read_scale samsung_scale)" "$(read_scale dell_scale)" "$(read_scale laptop_scale)"
  ;;

*)
  echo "Usage: $(basename "$0") {up|down|pin|reset|absorb|show}" >&2
  exit 1
  ;;
esac
