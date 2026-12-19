#!/usr/bin/env bash
# Delivery launcher only; keep it outside the local evidence/scripts directory.
set -euo pipefail
umask 077
repo="$HOME/code/nni"
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
name="f04-17f-step-d1b3b-native-build-r3.sh"
digest=97822156dca9014caab9f38c8e16040be63565d742c4b5f61eb586db2c0b03ce
topic=62f74954e312f58bc92575da6ca7fc07de7f33a3
commit=${1:?supply pinned transport commit}
[[ "$commit" =~ ^[0-9a-f]{40}$ ]]
git -C "$repo" cat-file -e "$commit^{commit}"
git -C "$repo" cat-file -e "$topic^{commit}"
test -d "$root" && test ! -L "$root"
test -d "$root/scripts" && test ! -L "$root/scripts"
script="$root/scripts/$name"
tmp=$(mktemp "$root/scripts/.driver-d1b3b-r3-XXXXXX")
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
# Validate embedded Python before running the controlled offline native build and load.
python3 -I -B - "$script" <<'VALIDATE'
import ast, re, sys
from pathlib import Path
src = Path(sys.argv[1]).read_text(encoding='utf-8')
parts = re.findall(r"<<'PY'[^\n]*\n(.*?)^PY$", src, flags=re.M | re.S)
assert len(parts) == 2, 'expected exactly two embedded Python controllers'
for p in parts: ast.parse(p)
print('Embedded Python syntax: PASS')
VALIDATE
bash "$script"
