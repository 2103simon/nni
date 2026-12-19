#!/usr/bin/env bash
# Delivery launcher only; keep it outside the local evidence/scripts directory.
set -euo pipefail
umask 077
repo="$HOME/code/nni"
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
name="f04-17f-step-d1b3d-lifecycle-policy.sh"
blob=ae3e383a1700149466b4fa103a9306c7ee04eb14
topic=62f74954e312f58bc92575da6ca7fc07de7f33a3
commit=${1:?supply pinned transport commit}
[[ "$commit" =~ ^[0-9a-f]{40}$ ]]
git -C "$repo" cat-file -e "$commit^{commit}"
git -C "$repo" cat-file -e "$topic^{commit}"
test -d "$root" && test ! -L "$root"
test -d "$root/scripts" && test ! -L "$root/scripts"
script="$root/scripts/$name"
tmp=$(mktemp "$root/scripts/.driver-d1b3d-XXXXXX")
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
# Validate embedded Python before running the npm lifecycle authorization policy source collection and read-only inventory.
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
