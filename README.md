# ESH Player

A lightweight [mpv](https://mpv.io/) front end for Linux with Vim-style controls, automatic playlists, and local playback history.

Open an episode and ESH Player queues the other videos in the folder. Launch it again to pick up where you left off. The interface runs inside mpv using its built-in Lua support and uses a separate configuration, so your usual mpv setup stays intact.

[![English playback controls over a blue Mandelbrot fractal, with a seek bar, track selectors, and volume slider](docs/screenshots/playback.webp)](docs/screenshots/playback.webp)

## Installation

ESH Player requires **mpv 0.40 or later** with Lua support. No build step, separate Lua interpreter, Qt, or GTK is required.

On CachyOS or Arch Linux, run the following commands as your regular user.

```sh
sudo pacman -S --needed mpv git
git clone https://github.com/esht4r/esh-player.git
cd esh-player
sh install.sh
```

Open **ESH Player** from your application launcher or run `~/.local/bin/esh-player --home`. The installer leaves your default media player unchanged.

To try it before installing, run `sh ./esh-player --home` from the repository root.

### Optional desktop integration

```sh
sudo pacman -S --needed ttf-jetbrains-mono mpv-mpris
```

- **JetBrains Mono** matches the font in the screenshots.
- **Waybar** can control playback through its `mpris` module. ESH Player loads `/usr/lib/mpv-mpris/mpris.so` automatically when present.
- **Niri** window rules can match the Wayland app ID `esh-player`.

## Language and display

Press `F2` at any time or click **Language** on the home screen. Choose **English**, **Русский**, or **System default**. The change takes effect immediately and persists across restarts. Both keyboard layouts work in either language.

By default, ESH Player checks `LC_ALL`, `LC_MESSAGES`, then `LANG`. The first nonempty value selects Russian for a Russian locale and English otherwise.

[![Home screen with the language selector and three recent videos](docs/screenshots/home.png)](docs/screenshots/home.png)

For larger controls, set `ESH_UI_SCALE` when launching the player. The default is `1`. The screenshots use `3` at 2560 × 1440. Click any screenshot to view it at full resolution.

```sh
env ESH_UI_SCALE=1.5 esh-player --home
```

## Usage

```sh
esh-player                              # Resume the most recent file
esh-player --home                       # Show recent files without resuming
esh-player "Episode 03.mkv"              # Queue videos from the same folder
esh-player "Episode 03.mkv" "Finale.mkv" # Play only these files, in order
```

With no arguments, ESH Player resumes the most recent file if it is unfinished and still available. Otherwise, it opens the home screen.

Opening one file queues others of the same media type in that folder. This works for audio too. The queue includes every matching file, even if the folder contains several shows.

If your shell cannot find `esh-player`, add `~/.local/bin` to your `PATH`. In Fish, run `fish_add_path ~/.local/bin` once.

[![Playback queue with the third of five videos selected](docs/screenshots/queue.webp)](docs/screenshots/queue.webp)

## Controls

Use lowercase letters without Shift. The same physical keys work with a Russian keyboard layout.

| Key | Action |
| --- | --- |
| `F2` | Choose the interface language |
| `o` / `i` / `p` | Browse files / view history / open the queue |
| `a` / `s` | Select an audio track / select or disable subtitles |
| `Space` or `Enter` | Play or pause, or confirm a menu selection |
| `h` / `l` or `←` / `→` | Seek backward or forward 5 seconds. In menus, go back or open the selection |
| `j` / `k` or `↓` / `↑` | Lower or raise the volume. In menus, move down or up |
| `b` / `n` | Previous / next file |
| `m` / `f` | Toggle mute / fullscreen |
| `Delete` | Remove the selected history entry and saved position. The file stays on disk |
| `Esc` | Close the menu, exit fullscreen, or hide the controls |
| `x` / `q` | Stop and return home / quit |

Click the video to play or pause. Right-click for the menu. Drag the seek bar or volume slider, or scroll to adjust the volume or move through a list. During playback, the controls hide after two seconds of mouse inactivity.

## Configuration and history

The installer uses the following paths with the default XDG settings.

| Path | Contents |
| --- | --- |
| `~/.local/bin/esh-player` | Symlink to the launcher |
| `~/.local/share/esh-player/` | Application files and playback settings |
| `~/.local/share/applications/esh-player.desktop` | Desktop entry |
| `~/.local/state/esh-player/language` | Interface language preference (`auto`, `en`, or `ru`) |
| `~/.local/state/esh-player/history.json` | Up to 80 local file paths, durations, and playback positions |

Edit [mpv.conf](mpv.conf) for playback settings, [esh/draw.lua](esh/draw.lua) for colors and the logo, or [esh/main.lua](esh/main.lua) for layout and key bindings. Run `sh install.sh` again to apply changes from your checkout.

Progress is saved every 15 seconds during playback, when you pause, and when a file closes. Positions under two seconds restart from the beginning. Multiple instances share one history file, so the last one to save can overwrite changes from another instance.

To clear history, close all instances and delete only `history.json`.

## Updating and uninstalling

From the repository root, pull the latest changes and rerun the installer. Back up any edits made directly in the installation directory first, as the installer replaces those files.

```sh
git pull --ff-only
sh install.sh
```

To remove the application and keep your language preference and playback history, run `sh install.sh --uninstall`.
