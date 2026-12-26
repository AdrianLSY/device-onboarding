#!/bin/bash
set -e

# Puts the RTX 3080 desktop on NVIDIA's 580 driver instead of the 6xx one
# CachyOS installs. From 2026-11-22 that machine kept freezing solid, often
# just after login or after waking, on driver 620.73 and again on 620.85.
# Others report the same lockup on an RTX 3080:
# https://github.com/NVIDIA/open-gpu-kernel-modules/issues/1697
#
# 580 has to be named here because chwd, CachyOS's driver picker, only offers
# it for cards the 6xx driver has dropped, and this one isn't dropped.
#
# This only installs what is missing. Driver updates are held back by
# ../pacman/.nvidia-hold.sh.
#
# To return to CachyOS's driver, delete this file and run:
#   sudo pacman -S nvidia-utils lib32-nvidia-utils opencl-nvidia \
#     lib32-opencl-nvidia nvidia-settings linux-cachyos-nvidia-open \
#     linux-cachyos-lts-nvidia-open
GPU="0x10de:0x2206" # GeForce RTX 3080

has_gpu() {
    local dev
    for dev in /sys/bus/pci/devices/*; do
        [[ "$(<"$dev/vendor"):$(<"$dev/device")" == "$GPU" ]] && return 0
    done
    return 1
}

if ! has_gpu; then
    echo "nvidia-580xx: no RTX 3080 here, skipping"
    exit 0
fi

INSTALLED="$(pacman -Qq)"
installed() { grep -qxF -- "$1" <<<"$INSTALLED"; }

# Each CachyOS kernel has its own package of prebuilt driver modules.
MODULES=()
while read -r module; do
    if installed "${module%-nvidia-580xx}"; then
        MODULES+=("$module")
    fi
done < <(pacman -Ssq '^linux-cachyos.*-nvidia-580xx$' | sort -u)

if (( ${#MODULES[@]} == 0 )); then
    echo "nvidia-580xx: no 580 modules found for the installed kernels" >&2
    exit 1
fi

MISSING=()
for pkg in nvidia-580xx-utils lib32-nvidia-580xx-utils opencl-nvidia-580xx \
    lib32-opencl-nvidia-580xx nvidia-580xx-settings "${MODULES[@]}"; do
    installed "$pkg" || MISSING+=("$pkg")
done

if (( ${#MISSING[@]} == 0 )); then
    echo "nvidia-580xx: already installed"
    exit 0
fi

# --ask 4 answers yes to "remove the conflicting package?", which --noconfirm
# alone answers no: every 580 package replaces its 6xx counterpart.
sudo pacman -S --needed --noconfirm --ask 4 "${MISSING[@]}"

# Flatpak apps draw through their own copy of the driver, which has to be the
# same version. `flatpak update` would also fetch it, but only after a reboot.
if command -v flatpak >/dev/null; then
    VERSION="$(pacman -Q nvidia-580xx-utils)"
    VERSION="${VERSION#* }"
    VERSION="${VERSION%-*}"
    sudo flatpak install --system --noninteractive -y flathub \
        "org.freedesktop.Platform.GL.nvidia-${VERSION//./-}" ||
        echo "nvidia-580xx: run 'flatpak update' after rebooting" >&2
fi

echo "nvidia-580xx: installed. Reboot now: until then, newly opened apps may fail to draw."
