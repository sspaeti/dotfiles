-- Extra autostart processes.
-- o.launch_on_start("my-service")
--
-- Converted 1:1 from the old autostart.conf.
--   o.launch_on_start(cmd)  ==  exec-once = uwsm app -- cmd
--   o.exec_on_start(cmd)    ==  exec-once = cmd

local home = os.getenv("HOME")
local ssp = home .. "/.config/hypr/sspaeti"

-- Additional Autostart sspaeti:
-- Replaced now with Walker clipboard. Before temporarly until
-- https://github.com/basecamp/omarchy/issues/126 is fixed
-- o.launch_on_start("clipse -listen")

-- daylight: since v.11 there is daylight included
-- o.exec_on_start("wlsunset -l 47.4095 -L 8.5514 -t 3500 -T 6500")
-- QUATTRO: hyprsunset is built into Hyprland now and Omarchy drives it via
-- `omarchy toggle nightlight` / hyprsunset.conf. Starting a second standalone
-- hyprsunset process fights with it, so this stays off. Re-enable only if
-- nightlight actually stops working.
-- o.launch_on_start("hyprsunset")

-- start terminal, obsidian, browser
o.exec_on_start(ssp .. "/autostart-apps.sh")

-- Restore personal background if in personal mode (overrides Omarchy's swaybg)
-- RETIRED 2026-12-08: Omarchy shell restores the last background itself from
-- ~/.local/state/omarchy/current/background. This overrode it on every login.
-- o.exec_on_start(ssp .. "/bg-mode-toggle.sh restore")

-- REMOVED 2026-08-28: monitor-hotplug-watcher.sh. It wiped the stored monitor
-- profile on every cable event, which is exactly the "it resets itself at random"
-- behaviour. monitors.lua now keeps the profile until a key is pressed, and only
-- falls back to auto-detection when the profile's monitor is genuinely absent.
-- Omarchy's own omarchy-hyprland-monitor-watch still handles clamshell and
-- dead-monitor recovery.

-- Unplug recovery for SUPER+ALT+1 (laptop panel disabled): when the last real
-- external goes away, Omarchy's own recover() is fooled by Hyprland's headless
-- "FALLBACK" output and leaves the laptop off -> black screen. This watcher
-- clears the toggle instead. Details + manual test in the script header.
-- Registered in CLAUDE.md section 3. Survives `hyprctl reload` only as a running
-- process; after editing the script: pkill -f monitor-unplug-recover; relaunch.
o.launch_on_start(ssp .. "/monitor-unplug-recover.sh")

-- Morgen calendar: do NOT launch it here.
-- 2026-09-05: no longer used (Google Calendar covers this now). The actual
-- autostart source was never this file -- QUATTRO/uwsm runs XDG autostart
-- entries, so ~/.config/autostart/morgen.desktop ("Exec=/opt/Morgen/morgen
-- --hidden") started it in the background as app-morgen@autostart.service.
-- Disabled it by adding `Hidden=true` to that .desktop file (standard XDG
-- autostart spec, honored by systemd-xdg-autostart-generator).
-- Verify with: systemctl --user status app-morgen@autostart.service
-- o.launch_on_start("morgen")

-- GPU guard: one-shot check ~20s after login. Warns if the GPU is already
-- degraded this boot, or if kernel/mesa/firmware changed and is untested.
-- Since 2026-09-23 also runs gpu-checks/kernel-check: we boot the stock arch
-- `linux` kernel (pinned, BOOT_ORDER first) instead of linux-omarchy because
-- 7.2.5-omarchy wedged the 890M 3x in 5 days. Critical popup if the running
-- kernel is not the acked one (omarchy update flipped it back), normal popup
-- if only the next boot would drift (BOOT_ORDER / IgnorePkg lost).
-- After a deliberate kernel change: `kernel-check --ack`.
-- Silent when everything is fine. No background process.
o.exec_on_start(ssp .. "/gpu-checks/gpu-session-check")
