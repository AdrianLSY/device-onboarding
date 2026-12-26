#!/bin/bash
# setup/pacman/.nvidia-hold.sh
#
# Keeps a system upgrade from changing the NVIDIA driver version. Prints the
# --ignore option to pass to `pacman -Su` or `yay -Su`, or nothing when no newer
# driver is waiting in the repos.
#
# Always ignoring the driver would not work: each CachyOS kernel package is tied
# to a module package for exactly that kernel, so pacman would refuse the whole
# upgrade at the next kernel release. While the driver version is unchanged,
# kernels and their modules upgrade together as usual. Once a newer driver is
# out, the repos build modules only for that one, so the kernels wait with it.
#
# Compares against the synced databases, so run `pacman -Sy` first, then upgrade
# with a plain -Su: another -y could fetch a driver this did not see.
# Used by everything here that upgrades the whole system: the pacman and yay
# runners, cider.sh and fish's `update`. Hidden, so the runner never mistakes it
# for a package.
SERIES=580xx # the driver ../tweak/nvidia-580xx.sh installs

DRIVER="nvidia-$SERIES-utils"

# "580.196.11-3" is driver 580.196.11, packaged for the third time.
HAVE="$(pacman -Q "$DRIVER" 2>/dev/null)" || exit 0
HAVE="${HAVE#* }"
HAVE="${HAVE%-*}"
NEXT="$(LC_ALL=C pacman -Si "$DRIVER" 2>/dev/null | awk '$1 == "Version" { print $3; exit }')"
NEXT="${NEXT%-*}"

[[ -n "$NEXT" ]] && (( $(vercmp "$NEXT" "$HAVE") > 0 )) || exit 0

HOLD=()
while read -r pkg; do
    HOLD+=("$pkg")
    if [[ "$pkg" == linux-*-nvidia-"$SERIES" ]]; then
        kernel="${pkg%-nvidia-"$SERIES"}"
        HOLD+=("$kernel" "$kernel-headers")
    fi
done < <(pacman -Qq | grep -- "$SERIES")

echo "NVIDIA driver $NEXT is out. Staying on $HAVE, so the kernels built for it wait too." >&2
echo "To take both: sudo pacman -Syu" >&2

(IFS=,; echo "--ignore=${HOLD[*]}")
