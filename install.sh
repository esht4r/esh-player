#!/bin/sh
set -eu
locale_name=${LC_ALL:-${LC_MESSAGES:-${LANG:-C}}}
message() {
    case "$locale_name" in
        ru|ru[_.@-]*|RU|RU[_.@-]*) printf '%s\n' "$2" ;;
        *) printf '%s\n' "$1" ;;
    esac
}
cd "$(dirname "$0")"
data=${XDG_DATA_HOME:-"$HOME/.local/share"}
dest=$data/esh-player
bin=$HOME/.local/bin
entry=$data/applications/esh-player.desktop
if [ "${1-}" = --uninstall ]; then
    if [ "$(readlink "$bin/esh-player" || :)" = "$dest/esh-player" ]; then
        rm -f "$bin/esh-player"
    fi
    if [ -f "$dest/.installed-by-esh" ]; then
        rm -f "$entry" "$dest/esh-player" "$dest/mpv.conf" "$dest/icon.svg" "$dest/.installed-by-esh" \
            "$dest/esh/main.lua" "$dest/esh/library.lua" "$dest/esh/draw.lua" "$dest/esh/i18n.lua"
        rmdir "$dest/esh" "$dest" 2>/dev/null || :
    fi
    message 'Playback history was preserved.' 'История сохранена.'
    exit 0
fi
command -v mpv >/dev/null || { message 'Install mpv first.' 'Сначала установи mpv.' >&2; exit 1; }
if [ ! -f "$dest/.installed-by-esh" ] && { [ -e "$dest" ] || [ -e "$entry" ]; }; then
    message "Application path already in use. Check $dest and $entry" "Путь приложения уже занят. Проверь $dest и $entry" >&2
    exit 1
fi
if [ -e "$bin/esh-player" ] || [ -L "$bin/esh-player" ]; then
    if [ "$(readlink "$bin/esh-player" || :)" != "$dest/esh-player" ]; then
        message "Path already in use: $bin/esh-player" "Путь занят: $bin/esh-player" >&2
        exit 1
    fi
fi
mkdir -p "$bin" "$dest/esh" "$data/applications"
touch "$dest/.installed-by-esh"
install -m 755 esh-player "$dest/"
install -m 644 mpv.conf icon.svg "$dest/"
install -m 644 esh/main.lua esh/draw.lua esh/i18n.lua esh/library.lua "$dest/esh/"
if [ ! -L "$bin/esh-player" ]; then ln -s "$dest/esh-player" "$bin/esh-player"; fi
cat >"$entry" <<DESKTOP
[Desktop Entry]
Type=Application
Name=ESH Player
GenericName=Media Player
GenericName[ru]=Медиаплеер
Exec="$dest/esh-player" -- %F
Icon=$dest/icon.svg
Terminal=false
Categories=AudioVideo;Player;
MimeType=video/mp4;video/x-matroska;video/webm;video/x-msvideo;video/quicktime;video/mp2t;audio/mpeg;audio/flac;audio/ogg;
Actions=Home;

[Desktop Action Home]
Name=Home
Name[ru]=Главная
Exec="$dest/esh-player" --home
DESKTOP
message "ESH Player installed. Run $bin/esh-player or use your application launcher." "Установлен ESH Player. Запуск через Fuzzel или $bin/esh-player"
