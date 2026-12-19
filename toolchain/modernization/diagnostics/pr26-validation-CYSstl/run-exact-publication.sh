#!/usr/bin/env bash
# Delivery launcher only; keep it outside the local evidence/scripts directory.
set -euo pipefail
umask 077
repo="$HOME/code/nni"
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
name="f04-17f-step-d1b2-exact-publication.sh"
digest=5845e99c837df1b5cf75ee7d9d6eb1e0140c526e58cd41088b129c41c01dde95
topic=e0a70dc6f5f784abe8e5ac6b002f5ad4ddd7eaaf
commit=${1:?supply pinned transport commit}
[[ "$commit" =~ ^[0-9a-f]{40}$ ]]
git -C "$repo" cat-file -e "$commit^{commit}"
git -C "$repo" cat-file -e "$topic^{commit}"
test -d "$root" && test ! -L "$root"
test -d "$root/scripts" && test ! -L "$root/scripts"
script="$root/scripts/$name"
tmp=$(mktemp "$root/scripts/.driver-d1b2-XXXXXX")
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
# Validate embedded Python before running the exact dependency publication.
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
