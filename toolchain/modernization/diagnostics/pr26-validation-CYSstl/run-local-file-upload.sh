#!/usr/bin/env bash
# Delivery launcher only; keep it outside the local evidence/scripts directory.
set -euo pipefail
umask 077
repo="$HOME/code/nni"
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
name="f04-17f-step-c2b2b4c3d1-azure-local-file-upload.sh"
digest=a0d09e90ad8d67ba924cc7b660ecaeff8dac090cc5b02926c9453e18f73a55ba
topic=bc537d9ddbcc0222d1380c5cd4c92e5e35349062
commit=${1:?supply pinned transport commit}
[[ "$commit" =~ ^[0-9a-f]{40}$ ]]
git -C "$repo" cat-file -e "$commit^{commit}"
git -C "$repo" cat-file -e "$topic^{commit}"
test -d "$root" && test ! -L "$root"
test -d "$root/scripts" && test ! -L "$root/scripts"
script="$root/scripts/$name"
tmp=$(mktemp "$root/scripts/.driver-download-XXXXXX")
trap 'rm -f -- "$tmp"' EXIT
git -C "$repo" show "$commit:toolchain/modernization/diagnostics/pr26-validation-CYSstl/scripts/$name" > "$tmp"
printf '%s  %s\n' "$digest" "$tmp" | sha256sum -c -
bash -n "$tmp"
if [[ -e "$script" || -L "$script" ]]; then
    test -f "$script" && test ! -L "$script"
    printf '%s  %s\n' "$digest" "$script" | sha256sum -c -
else
    ln -- "$tmp" "$script"
fi
rm -f -- "$tmp"
trap - EXIT
printf '%s  %s\n' "$digest" "$script" | sha256sum -c -
bash -n "$script"
service=systemd-timesyncd.service
implicit=$(cat /sys/module/hv_utils/parameters/timesync_implicit)
[[ "$implicit" == Y || "$implicit" == 1 ]]
previous=$(systemctl show "$service" --property=ActiveState --value)
printf 'Original service state: %s\n' "$previous"
[[ "$previous" == active || "$previous" == inactive ]]
restore() {
    rc=$?
    trap - EXIT
    if [[ "$previous" == active ]]; then
        printf 'Restoring synchronization service...\n'
        sudo systemctl start "$service" || rc=1
    fi
    actual=$(systemctl show "$service" --property=ActiveState --value) || rc=1
    printf 'Final service state: %s\n' "$actual"
    [[ "$actual" == "$previous" ]] || rc=1
    exit "$rc"
}
sudo -v
trap restore EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
sudo systemctl stop "$service"
actual=$(systemctl show "$service" --property=ActiveState --value)
printf 'Service state before diagnostic: %s\n' "$actual"
[[ "$actual" == inactive ]]
bash "$script"
