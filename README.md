# Device Onbording

My personal dotfiles for **macOS, Linux, and Windows**, plus a `setup.sh`
bootstrap that provisions a fresh machine (packages + system tweaks) and deploys
these configs.

The repo lives at an **external** path (e.g. `~/.dotfiles`), **not** at
`~/.config`. On macOS/Linux it deploys config *into* `~/.config` by per-app
**symlink** (`~/.config/<app>` → `~/.dotfiles/<tier>/<app>`), so editing through
the symlink is still editing the repo. Windows has no single `~/.config`, so it
deploys by an explicit manifest to per-app targets (see below).

## Layout

Content is split into OS **tiers**; the OS is chosen at runtime via `uname`:

- `macos/` — the macOS machine: `zsh/`, `zed/`, `ghostty/`, `aerospace/`,
  `vivaldi/`, `bin/` (`ssh-keypick`, `via-macro`), `micro/`, `starship.toml`, and
  its own `setup/` (`brew`, `tweak`).
- `linux/` — the Linux (Arch/CachyOS) machine: `fish/`, `hypr/`, `waybar/`,
  `alacritty/`, `swaync/`, `vicinae/`, `swaylock/`, `btop/`, `tmux/`, `gtk-*`,
  `qt5ct/`, `qt6ct/`, `zed/`, `micro/`, `pipewire/`, `wireplumber/`, `vivaldi-css/`,
  `vivaldi-stable.conf`, `mimeapps.list`, `bin/` (a
  symlink to `../macos/bin`, so both tiers share `ssh-keypick` and `via-macro`), and its own
  `setup/` (`pacman`, `yay`, `flatpak`, `app`, `asdf`, `tweak`).
- `windows/` — the native-Windows (Git Bash/MSYS) machine: its `setup/`
  (`winget`, `tweak`), app configs (`bash/`, `starship.toml`, `micro/`, `git/`,
  `windows-terminal/settings.json`, `bin/`), and a `.links` deploy manifest.
  Selected when `uname -s` reports `MINGW*`/`MSYS*`/`CYGWIN*` (WSL reports
  `Linux` → the `linux` tier). Ships with a full `winget` package set (60
  packages, counterpart of the macOS brew/ set), Windows-specific system tweaks
  (`explorer.sh`, `taskbar.sh`, `bash-profile.sh`, `default-apps.sh`,
  `power-settings.sh`, `openssh-server.sh`, `update-schedule.sh`), and exec
  wrappers for portable tweaks (`kicad-mcp.sh`, `onshape-mcp.sh`, `part-db-mcp.sh`,
  `kicad-libraries.sh`, `easyeda2kicad.sh`, `bitwarden-server.sh`,
  `cloudflare-cli.sh`, `graphify.sh`, `opencode-skills.sh`, `pre-commit.sh`,
  `ssh-keypick.sh`). Git multi-account via a bash git wrapper + shared
  `lib/git-multi-account.sh`.
- `lib/link.sh` — the shared symlink helper (bootstrap code, not config).
- Repo meta at the root (`setup.sh`, `README.md`, `CLAUDE.md`, `.gitignore`, …)
  is never symlinked into `~/.config`.

There is no `common/` tier: genuinely-shared config (`micro/`, and `zed/` with a
per-tier `settings.json`) is duplicated into both tiers by design. Shared code is
not duplicated: `linux/bin` links to `macos/bin`, and the Linux tweaks
`bitwarden-server.sh`, `graphify.sh`, `pre-commit.sh` and `ssh-keypick.sh` run
the macOS scripts of the same name.

## Bootstrap

Clone anywhere and run the entry point for your OS:

**macOS / Linux:**
```sh
git clone https://github.com/AdrianLSY/config.git ~/.dotfiles
~/.dotfiles/setup.sh
```

**Windows (fresh machine)**

Open Windows PowerShell 5.1 as your normal user in the cloned or extracted
repo folder. Run this command even if scripts are disabled by default.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1
```

The execution policy applies only to this process and its children. Group
Policy still takes precedence. `setup.ps1` installs Git for Windows if missing,
then runs `setup.sh` in Git Bash, where the native symlink check runs.

`setup.sh` (all platforms):

1. **Refuses to run as root** — never `sudo ./setup.sh`.
2. **Detects the OS** via `uname -s` and selects the `macos`, `linux`, or
   `windows` tier (errors on anything else).
3. On Windows, runs a **preflight** (before any change): errors out if `winget`
   is missing or a native symlink can't be created (Developer Mode off).
4. Runs a **repo-scoped, mode-preserving** `chmod u+rwX` (never touches
   `~/.config` or `.git`, and never flips git-tracked file modes — a bootstrap
   leaves `git status` clean).
5. On macOS, **ensures Command Line Tools** (git + clang, which Homebrew needs).
6. **Deploys the tier's configs** — macOS/Linux symlink each app dir into
   `~/.config` via backup-then-link (skipping the reserved `setup/`); Windows
   links each app to its manifest destination (`windows/.links`).
7. Runs the tier's `setup/.setup.sh` cascade (macOS: `brew` → `tweak`; Linux:
   `pacman` → `yay` → `flatpak` → `app` → `asdf` → `tweak`; Windows: `winget` →
   `tweak`), then exits with the cascade's true status. The runners provision
   what a fresh machine lacks: the macOS runner puts brew on `PATH` for the
   tweak phase (a first run from a stock terminal works end-to-end), the
   flatpak runner adds the `flathub` remote, and the asdf runner creates
   `~/.tool-versions`.

### Backup-then-link (safe on a machine with an existing `~/.config`)

For each app dir/file in the tier, `setup.sh`:

- **leaves it alone** if `~/.config/<app>` is already the correct symlink (no-op);
- **backs it up** to `<app>.bak.<timestamp>` if a real dir/file or a different
  symlink is in the way, then creates the symlink;
- **creates the symlink** if nothing is there.

Nothing is ever overwritten without a timestamped backup, and **unmanaged
`~/.config` entries** (`gh/`, `uv/`, `raycast/`, …) are never touched. Re-running
is idempotent. To roll back an app: remove its symlink and restore the `.bak.<ts>`.

The same rule extends to the tweaks: the macOS zsh tweak backs up a
pre-existing `~/.zshrc`/`~/.zprofile` to `<file>.bak.<timestamp>` instead of
deleting it, and a re-run of the whole bootstrap makes zero changes — no new
backups, no package reinstalls, and a clean `git status` in the repo.

### Prerequisites

- **macOS** — Command Line Tools (git + clang); `setup.sh` installs them for you;
  if the automated install stalls, run `xcode-select --install` and re-run.
- **Linux** — a working `pacman` (CachyOS/Arch base) is assumed; the bootstrap
  installs `yay` and the rest.
- **Windows** — the **`winget` client** (App Installer / Windows Package Manager)
  is required; **Developer Mode** must be on (Settings → Privacy & security →
  For developers) so native symlinks can be created without elevation. Run
  `setup.ps1` in PowerShell — it installs Git for Windows automatically, then
  hands off to `setup.sh` inside Git Bash. Or, if Git Bash is already set up,
  clone to `~/.dotfiles` and run `./setup.sh` from Git Bash directly.

### ChatGPT, Codex, OpenCode, T3 Code and OpenBot

The bootstrap installs OpenAI's and OpenCode's apps and terminal clients where
each ships, T3 Code's desktop app, and on Linux OpenBot's:

| Tool | macOS (`brew`) | Linux | Windows (`winget`) |
| --- | --- | --- | --- |
| ChatGPT desktop | `chatgpt` cask | `yay/chatgpt-desktop` (AUR repackaging of OpenAI's .deb) | `OpenAI.ChatGPT` |
| Codex CLI (ChatGPT terminal client) | `codex` cask | `pacman/openai-codex` | `OpenAI.Codex` |
| OpenCode desktop | `opencode-desktop` cask | `pacman/opencode-desktop` (Arch `extra`) | `Anomaly.OpenCode.Desktop` |
| OpenCode terminal client | `opencode` formula | `pacman/opencode` (Arch `extra`) | `Anomaly.OpenCode` |
| T3 Code desktop | `t3-code` cask | `yay/t3code-bin` (AUR repackaging of the official AppImage, the route T3 Code's README names) | `T3Tools.T3Code` |
| OpenBot desktop | not installed | `yay/openbot-bin` (AUR repackaging of the official AppImage) | not installed |

Five things to know:

- `update` on macOS (and its hourly LaunchAgent) upgrades the `codex` cask with
  every other package, so its version moves by itself.
- OpenCode Desktop is kept on the latest release by the bootstrap, not by its
  own updater, which never moved a v1 install to v2. The macOS brew runner and
  the Windows winget runner upgrade it when it is already installed instead of
  skipping it, and the hourly LaunchAgent upgrades it by name (it skips every
  other `auto_updates` cask, so `chatgpt` and `t3-code` still follow their own
  updaters; T3 Code checks its GitHub releases at launch and every four hours).
  Brew
  quits the app to swap it, so reopen it afterwards. On Linux, `update`'s
  `pacman -Su` upgrades it with the `opencode` CLI it depends on. Windows
  has no scheduled update, so a newer winget release arrives on the next
  `./setup.sh`, and winget-pkgs can trail the cask (2.0.29 against 2.3.0 when
  this was written).
- OpenCode Desktop sends Sentry error reports with no setting to turn them off.
- A T3 Code installed by hand from t3.codes (as on Adrian's Mac) is left as it
  is on macOS: the brew runner finds `/Applications/T3 Code (Beta).app` and skips
  the cask (the same check now covers every cask script), so Homebrew never
  adopts or replaces it, and the app updates itself. On Windows, a re-run runs
  `winget upgrade` on an installed T3 Code, as for OpenCode Desktop, which moves
  it only when it is behind winget's version (not checked for a copy installed
  from the GitHub release, which winget may not recognise). On Linux, update the
  AUR package with `yay`, as T3 Code's README says; the package is x86_64 only.
- OpenBot (<https://openbot.run>) is under the PolyForm Noncommercial license, so
  commercial use needs a paid one. It releases almost daily; `update` upgrades it
  through `yay`.

### easyeda2kicad (LCSC parts for KiCad)

On macOS and Windows, the `easyeda2kicad.sh` tweak installs
[easyeda2kicad](https://github.com/uPesy/easyeda2kicad.py), pinned to 1.0.1, as a
uv tool (`brew/uv.sh`, `winget/astral-sh.uv.sh`), the way `graphify.sh` installs
graphify. Rooftop's `kicad-design` skill runs it to fetch a part's symbol,
footprint and 3D model from LCSC by its C number into one shared library,
`easyeda2kicad --full --lcsc_id=C14663 --output ~/Documents/KiCad/easyeda2kicad/easyeda2kicad`.
The command goes into `~/.local/bin`: the macOS zsh config (`macos/zsh/.zshrc`)
puts that folder on PATH, the Linux fish config already does, and on Windows the
tweak runs `uv tool update-shell`. Linux has no tweak, because the KiCad tooling it serves
supports only macOS and Windows. A re-run with 1.0.1 installed changes nothing,
and `bash macos/setup/tweak/easyeda2kicad.sh --remove` uninstalls it (the
libraries it wrote stay).

KiCad writes its global symbol and footprint library tables only the first time
you open it, and until then the `kicad` server finds no libraries. On macOS and
Windows the `kicad-libraries.sh` tweak writes them: a missing table gets what
KiCad writes when you accept its default, plus the shared `easyeda2kicad`
library in `~/Documents/KiCad/easyeda2kicad/`, which it creates empty if needed.
A table you already have only gains the `easyeda2kicad` line, and the old file
is kept as `<table>.bak.<timestamp>`; one that already lists it is left alone.
Restart any open KiCad window to see the change.

### BetterDisplay Pro color mode (macOS)

The bootstrap installs BetterDisplay, but its Pro license and display settings
live in the app's user profile. In the BetterDisplay menu, expand the controls
for each external display, select **8-bit RGB Full Range** under **Color Mode**,
then enable **Configuration Protection → Color Mode**. Keep BetterDisplay set to
start at login so its Pro
protection can restore the selected mode after sleep or reconnect. These app
settings replace the former 15-second RGB LaunchAgent.

The selected mode must be available for the display's current resolution and
refresh rate. BetterDisplay's [CLI guide](https://github.com/waydabber/BetterDisplay/wiki/Integration-features,-CLI)
documents how to inspect the available connection modes when troubleshooting.

### Power, locking and charging (macOS)

`macos/setup/tweak/power-policy.sh` installs the `com.adrian.power-policy`
LaunchAgent. It keeps the Mac running with network access according to this
truth table, agreed on 9 November 2026 with Raycast Coffee's **Prevent display
sleep** on. The configured window is macOS's own display sleep and system sleep
setting for the current power source.

| # | External monitor(s) | Coffee | Power | Lid | Mac state | Mac screen | Monitor screens | Lock |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | connected | on | charger | open | stay awake | stay on | stay on | don't lock |
| 2 | connected | on | charger | closed | stay awake | stay off | stay on | don't lock |
| 3 | connected | on | battery | open | stay awake | stay on | stay on | don't lock |
| 4 | connected | on | battery | closed | stay awake | stay off | stay on | don't lock |
| 5 | connected | off | charger | open | stay awake | turn off after configured window | turn off after configured window | the moment the screen / monitor turns off |
| 6 | connected | off | charger | closed | stay awake | stay off | turn off after configured window | the moment the screen / monitor turns off |
| 7 | connected | off | battery | open | sleep after configured window | turn off after configured window | turn off after configured window | the moment the screen / monitor turns off |
| 8 | connected | off | battery | closed | sleep after configured window | stay off | turn off after configured window | the moment the screen / monitor turns off |
| 9 | none | on | charger | open | stay awake | stay on | none | don't lock |
| 10 | none | on | charger | closed | stay awake | stay off | none | lock |
| 11 | none | on | battery | open | stay awake | stay on | none | don't lock |
| 12 | none | on | battery | closed | stay awake | stay off | none | lock |
| 13 | none | off | charger | open | stay awake | turn off after configured window | none | the moment the screen / monitor turns off |
| 14 | none | off | charger | closed | stay awake | stay off | none | lock |
| 15 | none | off | battery | open | sleep after configured window | turn off after configured window | none | the moment the screen / monitor turns off |
| 16 | none | off | battery | closed | sleep | stay off | none | lock |

Events:

- Plugging in a monitor turns that monitor on.
- Pressing Escape on the lock screen turns the screens off; apps keep running.
  In rows 7 and 8 the Mac then sleeps, as it does when the monitor turns off
  from idle.
- Unplugging the monitor while the lid is closed acts like closing the lid
  (rows 10, 12, 14 or 16).
- Turning Coffee on while the lid is already closed does not lock.
- Unlocking after a lid-close lock does not lock again.

Raycast Coffee remains the manual override. The controller counts a live
`/usr/bin/caffeinate` process belonging to the logged-in user as Coffee only
when the Raycast app started it: its parent is Raycast Backend, whose parent is
the Raycast app. Coffee's `caffeinate` outlives Raycast, so after a Raycast
restart, update or quit it still counts by the arguments Coffee starts it with
(`/usr/bin/caffeinate -u` and Coffee's options) in its own session. A
`caffeinate` from anything else, such as the one Claude Code
holds while it works or one typed in a terminal, still blocks idle sleep by
itself but is not Coffee; `--status` lists it under `ignoredCaffeinatePIDs`.
Coffee's own menu bar cup fills for every `caffeinate`, these included, and
lists them as "External caffeination". Coffee is on for the controller only
while Coffee's **Stop Coffee Caffeination** item is enabled, or `--status`
lists a PID under `coffeePIDs`.
A connected external monitor
takes priority over lid-close locking, with Coffee either on or off and even
when the hub does not provide charging power. Opening or closing the lid while
docked preserves the active session and monitor output.

Without an external monitor, Coffee on makes an observed open-to-closed lid
transition lock the session and blank the displays while apps and networking
keep running. Turning Coffee on while the lid is already closed does not
interrupt the current session, and unlocking after a lid-close lock does not
cause repeated locking. With Coffee off, closing the lid on a charger locks the
session and blanks the displays while apps keep running, as with Coffee on; on
battery it locks and sleeps. Physical AC power keeps the Mac awake with the lid
open or closed.
A temporary macOS headless “Generic Display” placeholder does not count as a
connected monitor; normal USB/DisplayLink and mirrored monitors remain eligible.
Disconnecting the monitor while the lid is closed restores the undocked
Coffee-dependent rule. Power changes, Coffee toggles and controller restarts
preserve an active docked session.

Docked on battery with Coffee off (rows 7 and 8), the controller keeps the Mac
awake while the monitor is on, so closing the lid never sleeps it. Once the
monitor turns off, which locks the session, the controller lets the Mac sleep,
whatever turned it off: macOS's idle display sleep, Escape on the lock screen,
a hot corner or `pmset displaysleepnow`. With the lid closed it releases the
sleep block and requests sleep. With the lid open it releases the block and
leaves the moment to macOS's battery sleep setting, as in row 15. Keyboard or
mouse input after the screen goes off, or the monitor turning back on,
restores the block, so a key press that wakes a closed Mac keeps it awake. In
every other row, Escape only turns the screens off. The controller still runs
no inactivity timer of its own.

The hub's charging input drops for about a second roughly every 11 seconds, so
the controller counts the charger as gone only after 30 continuous seconds on
battery, and as back at once. A short drop never flips the sleep block or
sleeps a closed Mac; unplugging does after 30 seconds. The same 30 seconds apply
when the controller starts on battery.

Attaching a newly online external display makes one native display-wake request;
display sleep itself never triggers another wake. On the lock screen, Escape
turns displays off while apps and networking continue. Keyboard or mouse input
wakes the displays; normal authentication still applies. Escape is not remapped
inside applications. Unknown hubs may require macOS accessory approval before
their display, keyboard or mouse can work. Waking from full system sleep also
requires the hub/connection to generate a native hardware wake; the user agent
cannot execute while the CPU is asleep.

In **Raycast Settings → Coffee**, turn **Prevent display sleep** on, leave
**Prevent system sleep** on and leave **Prevent system sleep on AC power** off.
With Coffee on, the displays stay awake when the Mac is docked, or undocked
with the lid open, and macOS no longer locks or sleeps the display on idle.
Undocked with Coffee on, closing the lid still locks once and blanks the
displays, and Escape on the lock screen still blanks them: neither depends on
Coffee's display setting. With Coffee off, macOS owns idle display sleep and
locking, and the table above says when the Mac sleeps.
The controller does not run an independent inactivity timer.

**Open issue: T3 Code can keep the screen on, so the Mac never idle-sleeps.**
T3 Code's preview browser takes Chromium's "Capturing" display-sleep lock while
it screenshots, streams or records a page. It usually lets go within seconds,
but sometimes never does: on 17 and 18 November 2026 (T3 Code 0.1.9) one was
held for 19.5 hours, and the next was still held more than four hours later.
While it is held, the screens never turn off after the configured window, so
the session doesn't lock on idle and rows 7, 8 and 15 never sleep. Closing the
lid without a monitor still locks and blanks the displays, and in row 16 still
sleeps the Mac. `pmset -g assertions` shows the lock as
`NoDisplaySleepAssertion named: "Capturing"` held by T3 Code (Beta). T3 Code
has no setting for it, macOS lets no other process release it, and T3 Code's
signed app can't be patched, so the fix belongs to T3 Code. Until then,
quitting and reopening T3 Code releases the lock. The controller deliberately
does not work around it.

Configure **AlDente → Settings → Battery Care** as follows:

- **Charge Limit: 80%** (or the limit you choose later).
- Keep native macOS charge control enabled on supported macOS versions.
- **Sleep Behavior: Continue like before.** The power controller owns sleep;
  AlDente's other sleep modes conflict with this policy.
- **Sailing Mode: off**, so charging targets the selected limit rather than a
  lower sailing threshold.
- **Automatic Discharge: off**, so AlDente does not imitate unplugging.
- Keep Heat Protection enabled; it can pause charging while the battery is hot.

AlDente owns the charge limit independently of the lid policy. This Mac has
native charge control enabled and an active macOS 80% charge-limit policy;
the sleep controller does not change charging settings. The Mac stays
awake on AC with the lid open or closed, or with Coffee on; on battery with
Coffee off it sleeps as the table above describes. macOS can occasionally force a full
charge for battery calibration;
[AlDente cannot prevent that system override](https://apphousekitchen.com/macbook-charges-to-100-despite-charge-limit/).

The installer requires **Lock Screen → Require password … Immediately** and
the existing narrow administrator permission for these exact commands:
`sudo -n /usr/bin/pmset disablesleep 0` and `… disablesleep 1`. It reuses the
permission installed by Vorssaint's closed-lid feature without adding sudo
access. Keep Vorssaint's own Keep Awake feature off so only one controller
writes the sleep setting. If either permission is absent, the installer stops
with instructions; it does not silently weaken permissions or password policy.

To install or refresh just this policy, run:

```sh
bash macos/setup/tweak/power-policy.sh
```

The executable is copied outside the repo to
`~/Library/Application Support/device-power-policy/power-policy` so launchd can
run it when the repo is under Documents. `--status` prints current sensors and
the desired power state from this instant's readings, without the 30-second
charger settle or the docked screen-off rule; `--check` checks prerequisites without changing them;
`--once --dry-run` previews actions. Logs are in
`~/Library/Logs/device-power-policy.log`. Starting the agent with the lid
already closed preserves an active docked session. A physical charger/lid test is still needed
after setup; a dry run does not prove a real sleep/wake transition.

### Launcher, clipboard history and power menu (Linux)

[Vicinae](https://docs.vicinae.com), a Raycast-like launcher that runs many
Raycast extensions, does all three; the Mac keeps Raycast. Its server runs as
the `vicinae.service` user unit, which the `vicinae.sh` tweak enables, and
Hyprland binds the keys:

| Keys | Opens |
| --- | --- |
| Cmd+Space (Super+Space) | The launcher |
| Ctrl+V (keyd sends it as Super+V) | Clipboard history |
| Ctrl+K (keyd sends it as Super+K) | KeePassXC: search the database |
| Ctrl+J (keyd sends it as Super+J) | Bitwarden: browse the vault, through rbw |
| Ctrl+T (keyd sends it as Super+T) | Tailscale: devices, connect, exit node and its other commands |
| Ctrl+E (keyd sends it as Super+E) | Emoji picker |
| Ctrl+Z (keyd sends it as Super+Z) | Zed: open a recent project |
| Alt+Escape, or a click on the Waybar logo | Power commands, such as lock, suspend, log out, reboot and power off |

keyd sends only the physical Ctrl key's K, J, T, E, Z and V as Super, so Cmd+K,
Cmd+T and the rest still reach apps as Ctrl (new tab, address bar, and so on),
and Ctrl+Alt or Ctrl+Shift with those letters reaches them unchanged. Physical
Ctrl+Z therefore never reaches an app: Cmd+Z undoes, and suspends a job in a
terminal; redo stays Ctrl+Shift+Z or Cmd+Shift+Z.

The repo's settings are in `linux/vicinae/base.jsonc`. Changes made in Vicinae's
settings window (Ctrl+,) are written to `linux/vicinae/settings.json` and take
precedence. The `mac-black` theme, black and white like Waybar, is linked into
`~/.local/share/vicinae/themes` by the same tweak, because Vicinae loads themes
only from there. Raycast extensions install from Vicinae's
"Raycast Store" command (simpler ones work best), and Vicinae's own from its
"Store" command; both land in `~/.local/share/vicinae`, outside the repo.

The `vicinae-extensions.sh` tweak installs the four extensions behind those
keys the same way, unless they are already there:

- **KeePassXC**, from Vicinae's store, runs `keepassxc-cli` on
  `~/Dropbox/Keychain.kdbx`, set in `base.jsonc`. It asks for the database
  password on first use and then never locks, by choice. Until it locks, the
  database password and the extension's full export of the database (every
  entry's password, notes and TOTP secret) sit **unencrypted** in Vicinae's
  local storage, `~/.local/share/vicinae/vicinae.db`, and are never cleared
  while it never locks. Only processes running as your user can read it (the
  folder is mode 700). To have them cleared, set `lockAfterInactivity` in
  `base.jsonc` to a number of minutes. The first open shows "Something went
  wrong when accessing the database (exit code: 1)" before the unlock form,
  which is a bug in the extension, and the form submits with Ctrl+Enter. The
  database needs no key file.
- **Bitwarden (rbw)**, from Vicinae's store, runs
  [rbw](https://github.com/doy/rbw), a Bitwarden CLI that keeps the unlocked
  vault in an agent. The `rbw.sh` tweak points it at `https://vault.rooftop.my`
  as `adrian@rooftop.my`, the account the desktop app uses. Run `rbw login`
  once in a terminal; after that the extension offers to unlock, and rbw asks
  for the master password in a pinentry window and locks again after an hour.
- **Tailscale**, from Raycast's store (Vicinae's has none), runs
  `/usr/bin/tailscale`, set in `base.jsonc`. Connecting, disconnecting and
  picking an exit node need no sudo, because `app/tailscale.sh` makes you the
  operator.
- **Zed Recent Projects**, from Vicinae's store, lists the folders Zed opened
  recently and opens one in Zed. It finds `~/.local/bin/zed` and Zed's
  database itself, so `base.jsonc` sets nothing for it.

The emoji picker is built into Vicinae.

### Mac-style keys (Linux)

keyd (`linux/setup/tweak/keyd/default.conf`) makes Cmd (Super) act as Ctrl, so
Cmd+C and Cmd+V copy and paste. A terminal would read Cmd+C as an interrupt, so
in Alacritty only, `keyd-application-mapper` (run by the
`keyd-application-mapper` user unit, set up by the tweak of the same name) sends
Cmd+C as Ctrl+Shift+C, which copies. Physical Ctrl+C still interrupts, and
other apps are unchanged. Its per-app bindings are in
`linux/setup/tweak/keyd/app.conf`. The tweak adds you to the `keyd` group with
`sudo`; the group applies at the next login, and until then the unit's `newgrp`
stands in for it. keyd leaves Vicinae's virtual keyboard alone (an exclusion in
`[ids]`), so what Vicinae types isn't remapped: its pasted Ctrl+V would otherwise
arrive as Super+V.

Never open keyd's socket (`/var/run/keyd.socket`) by hand: keyd 2.6.0 hangs,
with every keyboard dead, when a client connects and closes without sending a
whole message. Use the `keyd` command, and recover with
`sudo systemctl restart keyd` (from SSH, or after replugging the keyboard).

### NVIDIA driver and freezes (Linux)

The RTX 3080 desktop froze solid every few days on NVIDIA's 620 driver, so
`linux/setup/tweak/nvidia-580xx.sh` installs the 580 driver there instead
(other machines are left alone). Reboot after it runs.

`update` and `./setup.sh` never change the driver version. When a newer 580
driver comes out they say so, and hold the kernels back with it, because
CachyOS builds each kernel's driver modules for one driver version only. To take
the new driver and kernels, run `sudo pacman -Syu`. Don't leave that for months:
the kernels get no security fixes while they wait.

`linux/setup/tweak/freeze-logging.sh` makes a freeze leave a trace, so the
machine may now restart by itself about 20 seconds after locking up. Afterwards,
look in:

```bash
sudo ls -R /var/lib/systemd/pstore   # kernel log saved at the moment it froze
journalctl -b -1 -e                  # end of the log from the previous boot
ls -t /tmp/Alacritty-*.log           # terminal windows, until the next reboot
```

### VIA macro converter (macOS and Linux)

`macos/bin/via-macro` turns text on the clipboard into VIA macro text that the
FNK X V81PL keyboard plays correctly, and puts the result back on the
clipboard. Its macro player drops plain punctuation, ignores a second tap of a key
tapped a moment before, and swallows one character after a key release, so the
script writes every character other than a letter or digit as an explicit press
and release.
It prints only the character and byte counts, saves nothing, and stops, leaving
the clipboard unchanged, if the text is already VIA macro text (`--force` converts
it anyway).

Both tiers deploy it to `~/.config/bin/via-macro`, which is not on `PATH`. Copy
the plain text, run it, then paste into a slot in VIA's Macros tab:

```sh
python3 ~/.config/bin/via-macro
```

It needs only Python 3 and the platform's clipboard tool: `pbpaste` and `pbcopy`
on macOS, `wl-paste` and `wl-copy` (wl-clipboard) on Wayland, `xclip` or `xsel`
on X11. With none installed it says so and exits. Windows does not deploy it (the
tier ships no app configs), but it also reads the clipboard through `powershell`
or `pwsh`, so it runs from a clone with `python macos/bin/via-macro`.

## Adding things

- **Package:** create `<tier>/setup/<pkgmgr>/<pkg>.sh` (macOS `brew`; Linux
  `pacman`/`yay`/`flatpak`/`asdf`/`app`; Windows `winget`). For name-based
  managers **the filename minus `.sh` must equal the skip-check identifier** —
  the package leaf name for brew/pacman/yay (e.g. `aws-cli-v2.sh` to match
  `pacman -Q aws-cli-v2`), the full dotted winget id for winget
  (e.g. `Mozilla.Firefox.sh`). A `yay` script installs `aur/<pkg>`, so a
  CachyOS repo's older build of the same name is never picked. An `app` or
  `asdf` script runs on every bootstrap and every `update`, so it must also
  upgrade an existing install to the latest release.
- **System tweak:** create `<tier>/setup/tweak/<name>.sh`. Runs every bootstrap,
  so make it idempotent.
- **New app config:** create `<app>/` under the relevant tier. On macOS/Linux no
  `.gitignore` edits are needed — the conventional deny-list tracks it, and it's
  symlinked into `~/.config` automatically. On Windows, also add a
  `windows/.links` line mapping the app to its destination (Windows configs are
  not auto-deployed by directory).

## Runtime state & secrets

Because config dirs are whole-dir symlinks, anything an app **writes** into its
config dir (e.g. zsh's self-compiled `.zshrc.zwc`, `.zsh_history`, micro's
`backups/`) lands in the repo tree — so those runtime/generated paths are
gitignored. `.gitignore` is a conventional deny-list (everything tracked by
default; cruft, logs, and runtime state ignored).

A **gitleaks pre-commit hook** (`.pre-commit-config.yaml`, installed by the
bootstrap) scans every staged change and blocks commits containing secrets.

Tracked shell scripts (`*.sh`, `setup.sh`) and the Windows manifest
(`windows/.links`) are pinned to **LF** line endings via `.gitattributes`, so
they keep working under bash — including Git Bash on Windows — regardless of
your local `core.autocrlf` setting.

## Branches

A **single branch** carries all machines; the OS is selected at runtime by
`setup.sh`. (This replaced the old branch-per-machine model.)
