#!/usr/bin/env bash
# Delivery launcher only; keep it outside the local evidence/scripts directory.
set -euo pipefail
umask 077
repo="$HOME/code/nni"
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
name="f04-17f-step-c2b2b4c3d3-azure-preheader-cancellation.sh"
digest=bb80657d52654f9ebecf68324d4c134a547a84ad6f71874432dce4d8f7efcbbb
topic=e626bd249dba229c6171b267e615dc57b6342b0b
commit=${1:?supply pinned transport commit}
[[ "$commit" =~ ^[0-9a-f]{40}$ ]]
git -C "$repo" cat-file -e "$commit^{commit}"
git -C "$repo" cat-file -e "$topic^{commit}"
test -d "$root" && test ! -L "$root"
test -d "$root/scripts" && test ! -L "$root/scripts"
script="$root/scripts/$name"
tmp=$(mktemp "$root/scripts/.driver-preheader-XXXXXX")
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
# Syntax checks on the exact payload before touching the synchronization service.
node="$root/../../node-v24.23.0-linux-x64/bin/node"
test -f "$node" && test ! -L "$node"
printf '%s  %s\n' 20cde0b1c49e2e26eb1807a4db216f18b015dd4c94e7a04fcab6b1bbaed35ec7 "$node" | sha256sum -c -
python3 -I -B - "$script" "$node" <<'VALIDATE'
import ast, re, subprocess, sys
from pathlib import Path
src = Path(sys.argv[1]).read_text(encoding='utf-8')
parts = re.findall(r"<<'PY'[^\n]*\n(.*?)^PY$", src, flags=re.M | re.S)
assert len(parts) == 2, 'expected exactly two embedded Python controllers'
trees = [ast.parse(x) for x in parts]
assign = [n for n in trees[0].body if isinstance(n, ast.Assign) and any(isinstance(t, ast.Name) and t.id == 'COMBINED_PROBE' for t in n.targets)]
assert len(assign) == 1
probe = ast.literal_eval(assign[0].value)
subprocess.run([sys.argv[2], '--check', '-'], input=probe.encode(), env={'PATH':'/usr/bin:/bin','LANG':'C.UTF-8'}, check=True)
print('Embedded Python and JavaScript syntax: PASS')
VALIDATE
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
