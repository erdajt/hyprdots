#!/usr/bin/env bash
# Sets up these dotfiles on a minimal Arch install: packages, configs, services and boot themes.
set -euo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/hyprdots"
BACKUP="$STATE/backup"

COMPONENTS=(packages hypr waybar dunst terminals fonts wallpapers zsh nvim shell
    clock github notifications vpn apps switches spotify discord brave grub ly network luks dual-boot)
OFF_BY_DEFAULT=(spotify discord brave network luks dual-boot)
WIDGETS=(clock github notifications vpn apps switches)

declare -A DESCRIBE=(
    [packages]="install every package the chosen components need, with one full system upgrade"
    [hypr]="hyprland, hyprlock and the theme switcher"
    [waybar]="the bar"
    [dunst]="notifications"
    [terminals]="ghostty and alacritty, fastfetch with the lain face"
    [fonts]="font rendering"
    [wallpapers]="~/Wallpapers, keeping your own pictures"
    [zsh]=".zshrc and zsh as your login shell"
    [nvim]="clone github.com/erdajt/nvim into ~/.config/nvim"
    [shell]="quickshell: animated wallpapers, launcher, wallpaper and theme pickers"
    [clock]="dashboard widget: the clock"
    [github]="dashboard widget: github activity through gh"
    [notifications]="dashboard widget: the last notifications"
    [vpn]="dashboard widget: mullvad with the globe"
    [apps]="dashboard widget: most used apps"
    [switches]="dashboard widget: focus silences notifications, keep on stops the idle lock, game stops every animation"
    [spotify]="spotify through spotify-launcher, themed by spicetify (needs spicetify-cli from the aur)"
    [discord]="the lain theme for vesktop (needs vesktop-bin from the aur)"
    [brave]="brave in gtk colors, terminal font for code, a plain new tab, no rewards, wallet, vpn, leo or news (needs brave-bin from the aur)"
    [grub]="the lain grub theme"
    [ly]="the lain login screen, enabled as the display manager"
    [network]="r8125 driver selection for a realtek rtl8125d (only for that card)"
    [luks]="the lain disk unlock screen (needs an encrypted root)"
    [dual-boot]="a windows entry in grub (needs windows on the disk)"
)

declare -A PACKAGES=(
    [hypr]="hyprland hyprlock swaybg swayidle wl-clipboard cliphist grim slurp jq libnotify playerctl brightnessctl
        wireplumber pipewire-pulse xdg-desktop-portal-hyprland imagemagick python python-pillow
        thunar firefox gtk3 noto-fonts noto-fonts-emoji ttf-cascadia-code-nerd"
    [waybar]="waybar"
    [dunst]="dunst"
    [terminals]="ghostty alacritty fastfetch"
    [zsh]="zsh"
    [nvim]="neovim git"
    [shell]="quickshell qt6-declarative qt6-imageformats"
    [github]="github-cli"
    [vpn]="mullvad-vpn"
    [ly]="ly"
    [spotify]="spotify-launcher"
)
BRAVE="$CONFIG/BraveSoftware/Brave-Browser"
SPOTIFY="$HOME/.local/share/spotify-launcher/install/usr/share/spotify"
APPLICATIONS="$HOME/.local/share/applications"

DRY_RUN=false
declare -A CHOSEN=()

usage() {
    cat >&2 <<EOF
Usage: install.sh [--only LIST | --without LIST] [--with LIST] [--dry-run] [--list]

  --only LIST      install just these components, comma separated
  --without LIST   install everything on by default except these
  --with LIST      also install components that are off by default
  --dry-run        print what would be done and change nothing
  --list           show the components
EOF
    exit 1
}

list() {
    for component in "${COMPONENTS[@]}"; do
        printf '  %-14s %s%s\n' "$component" "${DESCRIBE[$component]}" \
            "$(off_by_default "$component" && echo " (off by default)")"
    done
}

off_by_default() {
    [[ " ${OFF_BY_DEFAULT[*]} " == *" $1 "* ]]
}

choose() {
    local list="$1" value="$2" component
    IFS=, read -ra list <<< "$list"
    for component in "${list[@]}"; do
        [[ -n "${DESCRIBE[$component]:-}" ]] || { echo "Unknown component: $component (see --list)" >&2; exit 1; }
        if $value; then CHOSEN[$component]=1; else unset "CHOSEN[$component]"; fi
    done
}

chosen() {
    [[ -n "${CHOSEN[$1]:-}" ]]
}

run() {
    printf '+ %s\n' "$*"
    $DRY_RUN || "$@"
}

backup_once() {
    local target="$1"
    [[ -e "$target" && ! -e "$BACKUP/${target#"$HOME"/}" ]] || return 0
    run mkdir -p "$(dirname -- "$BACKUP/${target#"$HOME"/}")"
    run cp -a "$target" "$BACKUP/${target#"$HOME"/}"
}

copy() {
    local source="$1" target="$2"
    shift 2
    backup_once "$target"
    run mkdir -p "$target"
    run rsync -a "$@" "$source/" "$target/"
}

install_packages() {
    local component wanted=(rsync)
    for component in "${!PACKAGES[@]}"; do
        # package names have no glob characters, so word splitting is safe here
        chosen "$component" && wanted+=(${PACKAGES[$component]})
    done
    run sudo pacman -Syu --needed "${wanted[@]}"
}

install_shell() {
    local excludes=(--exclude '*.qsb.tmp') widget
    for widget in "${WIDGETS[@]}"; do
        chosen "$widget" && continue
        excludes+=(--exclude "widgets/*-$widget.qml")
        [[ "$widget" == vpn ]] && excludes+=(--exclude widgets/vpn/)
    done
    # replaced as a whole, so widgets left out are removed; staged first because the shell reloads on change
    run rsync -a --delete "${excludes[@]}" "$REPO/quickshell/" "$CONFIG/quickshell.new/"
    backup_once "$CONFIG/quickshell"
    run rm -rf "$CONFIG/quickshell.old"
    [[ -e "$CONFIG/quickshell" ]] && run mv "$CONFIG/quickshell" "$CONFIG/quickshell.old"
    run mv "$CONFIG/quickshell.new" "$CONFIG/quickshell"
    run rm -rf "$CONFIG/quickshell.old"
}

install_nvim() {
    if [[ -e "$CONFIG/nvim" ]]; then
        echo "Keeping the neovim config already at $CONFIG/nvim"
    else
        run git clone https://github.com/erdajt/nvim "$CONFIG/nvim"
    fi
}

install_zsh() {
    backup_once "$HOME/.zshrc"
    run cp "$REPO/.zshrc" "$HOME/.zshrc"
    [[ "$(getent passwd "$USER" | cut -d: -f7)" == */zsh ]] || run chsh -s /usr/bin/zsh
}

install_bar_gpu() {
    # nvml comes with the nvidia driver. without the module waybar leaves the gpu reading out and says so
    [[ -e /usr/lib/libnvidia-ml.so.1 ]] || return 0
    if ! command -v cc > /dev/null || ! pkg-config --exists gtk+-3.0 json-glib-1.0 2> /dev/null; then
        echo "No gpu reading in the bar: building it needs gcc and pkgconf" >&2
        return 0
    fi
    # the flags are many words, so word splitting is wanted here
    # shellcheck disable=SC2046
    run cc -O2 -shared -fPIC -o "$CONFIG/waybar/gpu.so" "$REPO/waybar/gpu.c" $(pkg-config --cflags --libs gtk+-3.0 json-glib-1.0)
}

install_gtk() {
    local settings="$CONFIG/gtk-3.0/settings.ini"
    backup_once "$settings"
    $DRY_RUN && { echo "+ set Adwaita dark in $settings"; return 0; }
    mkdir -p "$(dirname -- "$settings")"
    [[ -s "$settings" ]] || printf '[Settings]\n' > "$settings"
    sed -i '/^gtk-theme-name=/d; /^gtk-application-prefer-dark-theme=/d' "$settings"
    sed -i '/^\[Settings\]/a gtk-theme-name=Adwaita\ngtk-application-prefer-dark-theme=1' "$settings"
    command -v gsettings > /dev/null && gsettings set org.gnome.desktop.interface color-scheme prefer-dark || true
    local bookmarks="$CONFIG/gtk-3.0/bookmarks" dir
    for dir in P9 P9/code P9/code/go P9/code/js P9/code/rust .config; do
        [[ -d "$HOME/$dir" ]] && ! grep -qx "file://$HOME/$dir" "$bookmarks" 2>/dev/null && echo "file://$HOME/$dir" >> "$bookmarks"
    done
    if command -v xfconf-query > /dev/null; then
        xfconf-query -c thunar -p /last-show-hidden -n -t bool -s true
        xfconf-query -c thunar -p /misc-thumbnail-mode -n -t string -s THUNAR_THUMBNAIL_MODE_ALWAYS
    fi
    return 0
}

install_spotify() {
    command -v spicetify > /dev/null || { echo "Skipping spotify: install spicetify-cli from the aur first" >&2; return 0; }
    [[ -x "$SPOTIFY/spotify" ]] || $DRY_RUN || { echo "Skipping spotify: open spotify-launcher once so it downloads spotify" >&2; return 0; }
    copy "$REPO/spicetify" "$CONFIG/spicetify"
    run install -Dm644 "$REPO/applications/spotify-launcher.desktop" "$APPLICATIONS/spotify-launcher.desktop"
    run spicetify config spotify_path "$SPOTIFY" current_theme lain color_scheme lain overwrite_assets 1 \
        check_spicetify_update 0 inject_theme_js 0
}

install_discord() {
    local icon="$HOME/.local/share/icons/hicolor/256x256/apps/discord.png"
    run mkdir -p "$CONFIG/vesktop/themes" "$CONFIG/vesktop/settings"
    run install -Dm644 "$REPO/applications/vesktop.desktop" "$APPLICATIONS/vesktop.desktop"
    if [[ ! -e "$icon" && -e /usr/share/icons/hicolor/256x256/apps/discord.png ]]; then
        run install -Dm644 /usr/share/icons/hicolor/256x256/apps/discord.png "$icon"
    fi
    [[ -e "$icon" ]] || $DRY_RUN || echo "No discord icon found, install the discord package once so its icon can be kept" >&2
    if [[ -e "$CONFIG/vesktop/settings/settings.json" ]]; then
        echo "Turn the theme on in vesktop: settings, themes, lain"
    else
        $DRY_RUN || printf '{\n    "enabledThemes": ["lain.css"]\n}\n' > "$CONFIG/vesktop/settings/settings.json"
    fi
}

install_brave() {
    [[ -f "$BRAVE/Default/Preferences" ]] || $DRY_RUN || { echo "Skipping brave: open brave once so it makes a profile" >&2; return 0; }
    [[ ! -L "$BRAVE/SingletonLock" ]] || { echo "Skipping brave: close it first, it rewrites its settings when it quits" >&2; return 0; }
    backup_once "$BRAVE/Default/Preferences"
    $DRY_RUN && echo "+ merge brave/preferences.json into $BRAVE/Default/Preferences" || python3 - "$REPO/brave/preferences.json" "$BRAVE/Default/Preferences" <<'PYTHON'
import json, sys
def merge(into, new):
    for key, value in new.items():
        if isinstance(value, dict) and isinstance(into.get(key), dict):
            merge(into[key], value)
        else:
            into[key] = value
ours, path = sys.argv[1], sys.argv[2]
preferences = json.load(open(path))
merge(preferences, json.load(open(ours)))
json.dump(preferences, open(path, "w"), separators=(",", ":"))
PYTHON
    run sudo install -Dm644 "$REPO/brave/policies.json" /etc/brave/policies/managed/hyprdots.json
}

install_boot() {
    if chosen grub; then
        if [[ -f /etc/default/grub ]]; then run "$REPO/boot/grub-theme.sh"; else echo "Skipping grub: /etc/default/grub is missing" >&2; fi
    fi
    if chosen ly; then
        run "$REPO/boot/ly-theme.sh"
        systemctl is-enabled --quiet ly@tty2.service 2>/dev/null || run sudo systemctl enable ly@tty2.service
    fi
    if chosen network; then
        run sudo install -Dm644 "$REPO/network/modprobe.d/rtl8125.conf" /etc/modprobe.d/rtl8125.conf
        run sudo install -Dm644 "$REPO/network/modules-load.d/rtl8125.conf" /etc/modules-load.d/rtl8125.conf
        run sudo mkinitcpio -P
    fi
    chosen luks && run "$REPO/boot/luks-theme.sh"
    chosen dual-boot && run "$REPO/boot/dual-boot.sh"
    return 0
}

main() {
    local only="" without="" with=""
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --only) only="${2:?}"; shift ;;
            --without) without="${2:?}"; shift ;;
            --with) with="${2:?}"; shift ;;
            --dry-run) DRY_RUN=true ;;
            --list) list; exit 0 ;;
            *) usage ;;
        esac
        shift
    done
    [[ -n "$only" && -n "$without" ]] && usage
    [[ $EUID -ne 0 ]] || { echo "Run this as your user; it asks for sudo when it needs it" >&2; exit 1; }

    if [[ -n "$only" ]]; then
        choose "$only" true
    else
        for component in "${COMPONENTS[@]}"; do off_by_default "$component" || CHOSEN[$component]=1; done
        [[ -z "$without" ]] || choose "$without" false
    fi
    [[ -z "$with" ]] || choose "$with" true
    echo "Installing: $(for component in "${COMPONENTS[@]}"; do chosen "$component" && printf '%s ' "$component"; done)"

    chosen packages && install_packages
    chosen hypr && copy "$REPO/hypr" "$CONFIG/hypr" --exclude .theme-state --exclude .wallpaper-state --exclude .bar-state \
        --exclude hyprlock/active.conf
    chosen hypr && [[ ! -e "$CONFIG/hypr/hyprlock/active.conf" ]] && run cp "$REPO/hypr/hyprlock/active.conf" "$CONFIG/hypr/hyprlock/"
    chosen hypr && copy "$REPO/systemd/user" "$CONFIG/systemd/user"
    chosen hypr && install_gtk
    chosen waybar && copy "$REPO/waybar" "$CONFIG/waybar"
    chosen waybar && install_bar_gpu
    chosen dunst && copy "$REPO/dunst" "$CONFIG/dunst"
    chosen terminals && copy "$REPO/ghostty" "$CONFIG/ghostty" && copy "$REPO/alacritty" "$CONFIG/alacritty"
    # palette.py fills this on every theme switch, once it exists
    chosen terminals && run mkdir -p "$CONFIG/fastfetch"
    chosen fonts && copy "$REPO/fontconfig" "$CONFIG/fontconfig"
    chosen wallpapers && run mkdir -p "$HOME/Wallpapers" && run rsync -a "$REPO/Wallpapers/" "$HOME/Wallpapers/"
    chosen zsh && install_zsh
    chosen nvim && install_nvim
    chosen shell && install_shell
    chosen vpn && run sudo systemctl enable --now mullvad-daemon.service
    chosen spotify && install_spotify
    chosen discord && install_discord
    chosen brave && install_brave
    install_boot
    if chosen hypr; then
        [[ -s "$CONFIG/hypr/.theme-state" ]] || $DRY_RUN || echo rose-pine > "$CONFIG/hypr/.theme-state"
    fi
    if chosen hypr || chosen spotify || chosen discord || chosen brave; then
        if [[ -x "$CONFIG/hypr/scripts/palette.py" ]] || chosen hypr; then
            run "$CONFIG/hypr/scripts/palette.py" "$(cat "$CONFIG/hypr/.theme-state" 2>/dev/null || echo rose-pine)"
        else
            echo "The spotify, discord and brave themes are written by the hypr component, install it too" >&2
        fi
    fi
    chosen spotify && [[ -d "$CONFIG/spicetify/Themes/lain" ]] && run spicetify backup apply -n
    echo "Done. Log in to Hyprland; anything you had before is in $BACKUP."
    chosen github && ! gh auth status > /dev/null 2>&1 && echo "The github widget needs: gh auth login"
    chosen vpn && echo "The vpn widget needs a mullvad account: mullvad account login"
    return 0
}

main "$@"
