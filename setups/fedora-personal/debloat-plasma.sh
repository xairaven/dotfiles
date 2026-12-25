#!/bin/bash

# Removes KDE Plasma applications and services that are not needed,
# makes VLC the default audio/video player and disables the virtual keyboard.
# Safe to run many times: only installed packages are removed.
# Run as your regular user, NOT with sudo (sudo is requested for dnf only).

set -euo pipefail

if [ "$EUID" -eq 0 ]; then
    echo "Error: run this script as your regular user, without sudo." >&2
    exit 1
fi

packages=(
    # KDE PIM: mail, calendar, contacts. They start Akonadi (~1 GB of RAM).
    # akonadi-server itself stays: Kleopatra depends on it, but it does not run.
    kmail
    kontact
    korganizer
    kaddressbook
    kdepim-runtime
    # RSS reader
    akregator

    # Music notation software
    musescore

    # Games
    kmahjongg
    kmines
    kpat
    supertuxkart
    dosbox-staging

    # Matrix chat client
    neochat
    # Text-to-speech for people who cannot speak
    kmouth
    # Video and music players (VLC replaces them)
    dragon
    elisa-player
    # GNOME PDF viewer (Okular does the same)
    evince
    # Input method selector: does not support Plasma, fails on every login
    im-chooser
    imsettings
    # Google Drive in Dolphin
    kio-gdrive
    # Sharing folders over Samba from Dolphin
    kdenetwork-filesharing
    # KWallet GUI (the wallet itself stays)
    kwalletmanager5
)

# 1. Remove only the packages that are installed
installed=()
for package in "${packages[@]}"; do
    if rpm -q "$package" &>/dev/null; then
        installed+=("$package")
    fi
done

if [ ${#installed[@]} -eq 0 ]; then
    echo "Nothing to remove: all listed packages are already gone."
else
    echo "Installed packages to remove: ${installed[*]}"
    # dnf shows the full transaction and asks for confirmation
    sudo dnf remove "${installed[@]}"
fi

# 2. Make VLC (Flatpak) the default player for every audio/video type it supports
vlc_desktop=""
for dir in ~/.local/share/flatpak/exports/share/applications /var/lib/flatpak/exports/share/applications; do
    if [ -f "$dir/org.videolan.VLC.desktop" ]; then
        vlc_desktop="$dir/org.videolan.VLC.desktop"
        break
    fi
done

if [ -z "$vlc_desktop" ]; then
    echo "VLC Flatpak not found, skipping default player. Run apps/main-flatpak.sh first."
else
    mime_types=$(grep -m1 '^MimeType=' "$vlc_desktop" | cut -d= -f2 | tr ';' '\n' | grep -E '^(audio|video)/' || true)
    # In a Plasma 6 session xdg-mime calls `qtpaths`, which Fedora ships only as `qtpaths6`,
    # and prints "qtpaths: command not found" for every type. Hiding the KDE session from it
    # makes xdg-mime write ~/.config/mimeapps.list directly: the same file Plasma reads.
    for mime in $mime_types; do
        env -u KDE_FULL_SESSION -u KDE_SESSION_VERSION XDG_CURRENT_DESKTOP=generic \
            xdg-mime default org.videolan.VLC.desktop "$mime"
    done
    echo "VLC is now the default for $(echo "$mime_types" | wc -l) audio/video types."
fi

# 3. Disable the on-screen keyboard (plasma-keyboard, ~200 MB of RAM).
# Same as System Settings -> Keyboard -> Virtual Keyboard -> None.
kwriteconfig6 --file kwinrc --group Wayland --key InputMethod ""
echo "Virtual keyboard disabled."

echo "Done. Log out and log back in (or reboot) to apply everything."
