#!/usr/bin/env bash
# Delivery launcher only; keep it outside the local evidence/scripts directory.
set -euo pipefail
umask 077
repo="$HOME/code/nni"
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
name="f04-17f-step-d1b1-install-audit-r2.sh"
digest=0d7ef3415e6c808c3a96841efc5c5aa056270cc99d4b732d52fd584b641456f5
topic=fccf807dda99192f034c746a088aecbbba804c2b
commit=${1:?supply pinned transport commit}
[[ "$commit" =~ ^[0-9a-f]{40}$ ]]
git -C "$repo" cat-file -e "$commit^{commit}"
git -C "$repo" cat-file -e "$topic^{commit}"
test -d "$root" && test ! -L "$root"
test -d "$root/scripts" && test ! -L "$root/scripts"
script="$root/scripts/$name"
tmp=$(mktemp "$root/scripts/.driver-d1b1-r2-XXXXXX")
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
# Validate embedded Python before running the scripts-disabled install and audit.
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
