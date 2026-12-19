#!/usr/bin/env bash
# Delivery launcher only; keep it outside the local evidence/scripts directory.
set -euo pipefail
umask 077
repo="$HOME/code/nni"
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
name="f04-17f-step-d2a4-response-ownership.sh"
blob=b0667fd60fcb56090dfc763eea8549c3d6149744
topic=e4697ebc55f179410d02a5003f020f1cf10fe544
commit=${1:?supply pinned transport commit}
[[ "$commit" =~ ^[0-9a-f]{40}$ ]]
git -C "$repo" cat-file -e "$commit^{commit}"
git -C "$repo" cat-file -e "$topic^{commit}"
test -d "$root" && test ! -L "$root"
test -d "$root/scripts" && test ! -L "$root/scripts"
script="$root/scripts/$name"
tmp=$(mktemp "$root/scripts/.driver-d2a4-XXXXXX")
trap 'rm -f -- "$tmp"' EXIT
git -C "$repo" show "$commit:toolchain/modernization/diagnostics/pr26-validation-CYSstl/scripts/$name" > "$tmp"
test "$(git -C "$repo" hash-object "$tmp")" = "$blob"
bash -n "$tmp"
if [[ -e "$script" || -L "$script" ]]; then
    test -f "$script" && test ! -L "$script"
    test "$(git -C "$repo" hash-object "$script")" = "$blob"
else
    ln -- "$tmp" "$script"
fi
rm -f -- "$tmp"
trap - EXIT
test "$(git -C "$repo" hash-object "$script")" = "$blob"
bash -n "$script"
# Validate embedded Python before running the isolated response ownership implementation candidate.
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
