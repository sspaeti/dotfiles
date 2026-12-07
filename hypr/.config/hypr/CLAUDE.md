# Agent Notes — Omarchy Code Duplication Registry

This config forks/wraps Omarchy code in several places. Omarchy updates change the
upstream copies (`/usr/share/omarchy/`), but our copies stay frozen. **Whenever you
work in this repo — and especially after any `omarchy update` — check the
duplications below for upstream drift and re-apply our intentional deltas onto the
new upstream code.**

Rules:

- Never edit `/usr/share/omarchy/` — re-sync means: copy new upstream, re-apply our delta.
- When you create a NEW wrapper, intercept, or plugin clone of Omarchy code, **add it to this registry**.
- A drift check that finds changes: show the user the upstream diff before re-syncing.

## 1. Forked scripts (high drift risk — full copies of Omarchy logic)

These duplicate upstream logic, so upstream fixes do NOT reach us automatically.

| Local (in `sspaeti/`) | Upstream | Intentional delta |
|---|---|---|
| `omarchy-system-lock-wrapper.sh` | `$(which omarchy-system-lock)` | Skips `1password --lock` (no fingerprint reader; master password every unlock unacceptable). Header documents the diff command. |
| `omarchy-system-lid-close-wrapper.sh` | `$(which omarchy-system-lid-close)` | Lid close (Omarchy 4.0.4+) locks via our lock wrapper instead of stock `omarchy-system-lock`, so it doesn't run `1password --lock`. Bound to `switch:on:Lid Switch` in `bindings.lua` (stock bind unbound). |
| `omarchy-system-menu` | `system.*` entries in `/usr/share/omarchy/default/omarchy/omarchy-menu.jsonc` + the `omarchy-system-*` binaries they call | tmux-aware shutdown/restart; Lock routes to the lock wrapper. Bound to SUPER+ESCAPE / SUPER+grave in `bindings.lua`. |
| `omarchy-system-menu-intercept` | Same `system.*` entries (uses `omarchy-state` like upstream) | Intercepts to add tmux-aware shutdown/restart. |
| `omarchy-menu` | Dispatcher over `$(which omarchy-menu)` | Routes "system" to our `omarchy-system-menu`, passes everything else through. Bound to SUPER+CTRL+ALT+SPACE. |
| `omarchy-theme-bg-next` | `$(which omarchy-theme-bg-next)` | Compares backgrounds by `readlink -f` on both sides. Upstream compares the realpath stored by `bg-set` against raw theme-dir entries, which never match the symlinked pics-* backgrounds, so cycling got stuck on the first image. Bound to SUPER+ALT+CTRL+T. Drop the fork if upstream fixes the comparison. |

Check: `diff <(cat "$(which <upstream>)") ~/.config/hypr/sspaeti/<local>` — anything beyond the documented delta = upstream drift.

## 2. Cloned shell plugins (high drift risk — frozen forks)

Live in `~/.config/omarchy/plugins/` (the **omarchy** stow package of this dotfiles
repo, not hypr). Created with `omarchy plugin clone`; the stock plugin is disabled in
`shell.json` (`disabledPlugins`), so upstream plugin fixes do NOT load anymore.

| Clone | Upstream source | Intentional delta |
|---|---|---|
| `sspaeti.idle` | `/usr/share/omarchy/shell/plugins/services/idle/` | `Service.qml` lockSystem() runs `~/.config/hypr/sspaeti/omarchy-system-lock-wrapper.sh` instead of `omarchy-system-lock` (skip 1Password lock on idle lock). |
| `sspaeti.clipboard` | `/usr/share/omarchy/shell/plugins/clipboard/` | Deployed from fork repo `~/git/omarchy/omarchy-clipboard-plugin` (`make deploy`) — OCR + copy-only workflow. **Do not edit in place; edit the repo and redeploy.** |
| `sspaeti.emojis` | `/usr/share/omarchy/shell/plugins/emojis/` | Copy-only: `wl-copy`, no `wtype` auto-paste. Custom `emojis.json`. Extra "Nerd Fonts" tab (Tab/Ctrl+T, grep-streamed `nerdfonts.tsv`, glyph-name footer) adapted from [farangkao/omarchy-emojis-nerd](https://github.com/farangkao/omarchy-emojis-nerd) (MIT, see plugin `THIRD_PARTY_NOTICES.md`); dataset comes straight from [ryanoasis/nerd-fonts](https://github.com/ryanoasis/nerd-fonts) `glyphnames.json`: `make check` / `make update` in the plugin dir (`update-nerdfonts.py`, version in `NERDFONTS_VERSION`; applies on next search, no restart). |
| `sspaeti.clock` | `/usr/share/omarchy/shell/plugins/panels/clock/` | Custom `BarWidget.qml` (clock format). |
| `sspaeti.weather` | `/usr/share/omarchy/shell/plugins/panels/weather/` | Custom `BarWidget.qml`. |
| `sspaeti.agents` | Omarchy **4.0.6** `/usr/share/omarchy/shell/plugins/agents/` (from `/var/cache/pacman/pkg/omarchy-4.0.6-1-x86_64.pkg.tar.zst`, NOT the current 4.5 one) | Deliberately frozen at the 4.0 layout: provider tabs, limits, tokens by day, tokens by model. 4.5 replaced that with a provider list plus Theme/Plugin/App "starter prompt" buttons. Only change: `ipcTarget` is `sspaeti.agents`. Data still comes from the stock `omarchy-agent-usage-update` collectors (`~/.local/state/omarchy/agents/usage/*.json`, which need `modelUsage`/`limits`/`recentDays`). Stock `omarchy.agents` is in `disabledPlugins`. After updates, check that the record fields still exist (`jq keys ~/.local/state/omarchy/agents/usage/claude.json`). Drift diffing against upstream doesn't apply. |
| `sspaeti.workspaces` | `/usr/share/omarchy/shell/plugins/bar/widgets/Workspaces.qml` (pre-4.5 base; 4.5 upstream is per-monitor-block based and NOT used, see 3c) | Global ids 1-10. Each bar shows only its monitor's share: 2+ monitors → external 1-5, eDP 6-10; single monitor → 1-10; plus any workspace currently on that monitor. Active glyph = workspace *shown* on that monitor (not just the focused one). Monitor via `QsWindow.window.screen` + `Hyprland.monitorFor` (borrowed from 4.5 upstream). If the split in `monitors.lua` profiles changes, update `workspaceIds()`. |

Check (per plugin): `diff -ru --exclude=manifest.json <upstream-dir> ~/.config/omarchy/plugins/<clone>/`
(`manifest.json` always differs: id/clonedFrom rewrite. For `sspaeti.workspaces`, diff `Workspaces.qml` against the single upstream file.)

After editing a clone: hot-reloads on save; if not, `omarchy restart shell`.

## 3. Thin wrappers (low drift risk — call the stock command, add pre/post steps)

Break only if the upstream CLI, flags, or paths change. Sanity-check after updates;
no line-by-line diff needed.

- `sspaeti/omarchy-capture-screenshot-wrapper.sh` → calls `omarchy-capture-screenshot`, then opens annotation editor
- `sspaeti/omarchy-capture-screenrecording-kdenlive` → wraps `omarchy-capture-screenrecording` for Kdenlive-friendly output
- `sspaeti/omarchy-menu-wrapper` → calls `omarchy-menu`, restores personal background after theme switch
- `sspaeti/autostart-apps.sh` → resolves the default browser via `omarchy-cmd-default-browser` (upstream `hidden=true` helper; falls back to `XDG_CURRENT_DESKTOP= xdg-settings get default-web-browser`). Plain `xdg-settings` inside the session returns the `omarchy-browser.desktop` link-handoff shim since 4.0.6 (`~/.config/hyprland-mimeapps.list`), which is no binary and has no `StartupWMClass` → browser never launched + 60s window-wait timeout. Script now fails fast with a notification if the resolved name is not a command. Check after updates: `omarchy-cmd-default-browser` still prints a real `*.desktop` (not `omarchy-browser.desktop`).
- `sspaeti/omasnap-capture.sh` → wraps `omasnap` (external fork, see below), sets monthly Printscreen save dir
- `~/.config/omarchy/extensions/omarchy-menu.jsonc` → overrides menu entry `system.lock` to run our lock wrapper instead of stock `omarchy-system-lock` (else menu > System > Lock would lock 1Password)
- `sspaeti/text-size-step.sh` → wraps `omarchy-display-text-size` (which only takes an absolute px value) to give up/down/reset stepping
- `sspaeti/monitor-unplug-recover.sh` (autostart.lua) → listens to Hyprland `monitorremoved` and clears the `internal-monitor-disable` toggle when no real external is left. Works around `omarchy-hyprland-monitor-external-active` counting Hyprland's headless `FALLBACK` output (created when the last enabled output goes away) as a live external, which makes upstream `omarchy-hyprland-monitor-internal recover` a no-op → black screen after unplug with SUPER+ALT+1 on. **Drop it once upstream's `external-active` filter excludes `^FALLBACK$`** (check with `cat "$(which omarchy-hyprland-monitor-external-active)"` after updates).
- `sspaeti/pkg-pin.sh` → manages the `IgnorePkg` line in `/etc/pacman.conf` (`list` / `pin` / `unpin` / `deps`). `omarchy-update` runs plain `pacman -Syu`, which honors it and ABORTS (never overrides) when another package needs a newer pinned one; `pkg-pin.sh deps PKG` shows who. Currently pinned: kernel + Hyprland stack (see `pkg-pin.sh list`) while the 5K-monitor Aquamarine crash and amdgpu MES hang are open.
- `sspaeti/pkg-audit.sh` → finds your own (non-Omarchy-base) packages that look unused (`list`, `review` = fzf multi-select → `pacman -Rns`, `aur` = source-built AUR pkgs that make yay slow, `orphans`, `big`). Usage signals are heuristics (shell history, binary atime, config-dir mtime); never remove `sys`-kind rows on its say-so.

## 3b. Parser coupling to Omarchy internals (medium drift risk)

`sspaeti/monitor-scale.sh` (SUPER+ALT+3 "pin scale") rewrites three bare literals in
`monitors.lua` (one per monitor: home Samsung 5K, work Dell 4K, laptop):

```lua
local samsung_scale = 2
local dell_scale = 1.6
local laptop_scale = 1.6
```

This shape is load-bearing for **two** parsers, so keep each one a bare number
alone on its line:

1. `monitor-scale.sh` itself — its `sed` target.
2. **`omarchy-hyprland-monitor-clamshell`** (upstream) — text-parses `monitors.lua`
   for the internal monitor's configured scale/position and re-asserts it with
   `hyprctl eval` after every monitor event *and on a 2s poll while docked*.
   Our `eDP-1` rules use `output = laptop` (a variable), which its rule regex
   cannot match, so it falls through to the catch-all `hl.monitor({ output = "",
   ... scale = laptop_scale })`. It resolves that bare word via
   `local laptop_scale = <n>`. If it resolves to nothing it force-evals eDP-1 to
   **scale 2 at `position = auto`**, i.e. it fights whatever we just set.

Pinning the literal (instead of layering an override elsewhere) is deliberate:
it keeps upstream's machinery in agreement with us rather than racing it.

**Do not bind the scale keys to `omarchy-hyprland-monitor-scaling up|down`.** It
applies the new scale at `position = "auto"`, so Hyprland re-places the monitor and
the external jumps to the right of the laptop — the office/home arrangement is
destroyed on every scale step. `monitor-scale.sh up|down` steps the literal and
reloads instead, so `monitors.lua` recomputes every position from the new scale.
It also keeps a 5s sticky target (`$XDG_RUNTIME_DIR/monitor-scale-target`): scaling
the external shrinks its logical width, the laptop slides left to stay flush, and
the cursor can land on the laptop — without stickiness the next press would scale
the wrong monitor. An unknown external (projector) has no profile geometry to
protect and falls through to Omarchy's live path.

**Display panel absorb.** The Omarchy display panel runs `omarchy-hyprland-monitor-scaling <n>`,
whose `persist_scale()` inserts `hl.monitor({ output = "<port>", ... scale = N })` after the
catch-all. Our profiles override that (panel scale "snapped back" to the literal), and the
clamshell watcher would match it as the eDP-1 rule (`position = auto`). So `monitors.lua`
detects such a line on load and runs `monitor-scale.sh absorb` detached: it folds the scale
into the matching `*_scale` literal, deletes the line, reloads. Panel click == `up`/`down`.
Check after updates: `persist_scale` still inserts a one-line rule of that shape
(`grep -n 'print "hl.monitor' "$(which omarchy-hyprland-monitor-scaling)"`); test by running
`omarchy-hyprland-monitor-scaling 2`, then after 4s the scale must stick and no
`output = "eDP-1"` line may remain.

`SUPER+ALT+3` (pin) remains for scale changes made via the Omarchy menu, which still
go through the `position = auto` path.

Check after `omarchy update`: re-read `$(which omarchy-hyprland-monitor-clamshell)`
and confirm `lua_local_value` / `configured_monitor_value` still resolve a bare
`local <name> = <number>`. Verify live with:

```bash
hyprctl eval 'hl.monitor({ output = "<ext>", mode = "...", position = "auto", scale = 2 })'
~/.config/hypr/sspaeti/monitor-scale.sh pin
sleep 6 && hyprctl monitors -j | jq -r '.[] | "\(.name) \(.x)x\(.y) \(.scale)"'  # must not have reverted
~/.config/hypr/sspaeti/monitor-scale.sh reset && hyprctl reload   # Samsung 2, Dell 1.6, laptop 1.6
```

## 3c. Opt-out of Omarchy 4.5 per-monitor workspaces (medium drift risk)

Omarchy 4.5 `default/hypr/monitor-workspaces.lua` gives each monitor a block of ten
ids (laptop 1-10, next 11-20; blocks persisted in `~/.local/state/omarchy/monitor-workspaces`)
and binds SUPER+N to "slot N on the focused monitor". Its `reconcile()` renumbers on every
reload/monitor event, which broke our profile rules (1-5 external, 6-10 laptop → renamed to 11-15).
No config switch exists (`SLOTS = 10` is a local).

End of `monitors.lua` restores the pre-4.5 global model:
- `o.workspaces.reconcile = function() end` — stock `hl.on` handlers call `M.reconcile`
  at runtime and `o.workspaces` is `M`, so this stops all renumbering.
- `o.rebind` SUPER / SUPER+SHIFT / SUPER+SHIFT+ALT + `code:10..19` to plain
  `hl.dsp.focus` / `hl.dsp.window.move` with global ids.

Check after `omarchy update`: `grep -n "M.reconcile\|o.workspaces = M\|code:" /usr/share/omarchy/default/hypr/monitor-workspaces.lua /usr/share/omarchy/default/hypr/bindings/tiling.lua`
— handlers must still call `M.reconcile(...)` via the table (not a local function), and stock
workspace binds must still be keyed `SUPER + code:N`. Verify live: `hyprctl reload; hyprctl workspaces -j | jq -c '.[]|{id,monitor}'` → 1-5 on external, 6-10 on eDP-1, nothing ≥11.
If workspaces ever end up as 11-15 again: `hyprctl dispatch 'hl.dsp.workspace.change_id({ workspace = "11", id = 1 })'` etc.

(`omarchy-update-sspaeti` deleted 2026-08-24: its `mise deactivate` was a no-op when run as a
script — the subcommand only prints shell code — and upstream `omarchy-update` now has an
explicit mise step.)

(`monitor-hotplug-watcher.sh` deleted 2026-08-28: it wiped the stored monitor profile on every
cable event, causing the layout/scale to reset at seemingly random moments. `monitors.lua` now
keeps the profile until a key is pressed and only auto-detects when the stored profile's monitor
is genuinely absent. Upstream `omarchy-hyprland-monitor-watch` still covers clamshell and
dead-monitor recovery.)

## 4. External fork repos (separate git repos, own upstream tracking)

- `~/git/omarchy/omarchy-clipboard-plugin` — fork of the Omarchy clipboard plugin; deploys to `sspaeti.clipboard` via `make deploy`
- `~/git/omarchy/omasnap` — omasnap fork (branches: `feat`=PR work, `local`/`personal`=installed version)

Sync these with `git fetch upstream` + rebase in their own repos, not here.

## Drift-check procedure (occasional / after `omarchy update`)

1. Run the diff commands from sections 1 and 2.
2. Expected: only the intentional deltas listed above. Anything else = upstream changed.
3. On drift: show the user what upstream changed, then re-apply our delta onto the new upstream copy (don't keep the stale base).
4. Section 3 wrappers: verify the wrapped commands still exist and flags still work.
