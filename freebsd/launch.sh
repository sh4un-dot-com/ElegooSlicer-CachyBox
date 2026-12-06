#!/bin/sh
set -eu

ubuntu_root=/compat/elegoo-slicer
data_dir="$HOME/.local/share/elegoo-slicer-freebsd"
app="$data_dir/current/AppRun"

if [ -z "${DISPLAY:-}" ] && [ "$#" -eq 0 ]; then
    printf '%s\n' 'Elegoo Slicer requires an X11 or Xwayland session with DISPLAY set.' >&2
    exit 1
fi
if [ ! -x "$app" ]; then
    printf '%s\n' 'Elegoo Slicer is missing. Run the installer again.' >&2
    exit 1
fi

# The AppImage creates its settings directory inside ~/.config.
mkdir -p -m 0700 "$HOME/.config"

if [ -n "${DISPLAY:-}" ]; then
    config_dir="$HOME/.config/ElegooSlicer"
    config_file="$config_dir/ElegooSlicer.conf"
    if [ ! -e "$config_file" ]; then
        mkdir -p -m 0700 "$config_dir"
        # Skip the splash screen, which can stall startup under Linuxulator.
        (
            config_tmp=$(mktemp "$config_dir/.config.XXXXXXXX")
            trap 'rm -f "$config_tmp"' EXIT
            printf '%s\n' '{"app":{"show_splash_screen":false}}' > "$config_tmp"
            ln -h "$config_tmp" "$config_file" 2>/dev/null || [ -f "$config_file" ]
        )
    fi
fi

session_dir=$(mktemp -d "$data_dir/session.XXXXXXXX")
trap 'rm -rf "$session_dir"' EXIT
trap 'exit 1' HUP INT TERM

# Xwayland can put its cookie outside the paths shared with Ubuntu.
xauth="$HOME/.Xauthority"
authority=${XAUTHORITY:-$xauth}
if [ -n "${DISPLAY:-}" ] && [ -r "$authority" ]; then
    xauth="$session_dir/Xauthority"
    cat "$authority" > "$xauth"
fi

chroot -n "$ubuntu_root" /usr/bin/env -i \
    HOME="$HOME" USER="$(id -un)" PATH=/usr/bin:/bin LANG=en_US.UTF-8 \
    TMPDIR="$session_dir" XDG_RUNTIME_DIR="$session_dir" \
    DISPLAY="${DISPLAY:-}" XAUTHORITY="$xauth" GDK_BACKEND=x11 \
    SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt \
    LIBGL_ALWAYS_SOFTWARE=1 \
    /bin/sh -ec 'cd "$1" 2>/dev/null || cd "$HOME"; shift; exec "$@"' sh "$PWD" "$app" "$@"
