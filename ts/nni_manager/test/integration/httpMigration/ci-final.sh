#!/usr/bin/env bash
# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.
# CI-only disposable source checkout; never execute on a maintainer checkout.
set -euo pipefail
[[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_OS:-}" == Linux ]]
repo=$(git rev-parse --show-toplevel)
work="$repo/ts/nni_manager"
pipeline="${NNI_LOCKED_PIPELINE_OUTPUT:?}"
node_root="$pipeline/work/node-minimal"
node="$node_root/bin/node"
python="${NNI_FINAL_PYTHON:?}"
out="${NNI_FINAL_OUTPUT:?}"
[[ "$out" == "$RUNNER_TEMP/"* && "$python" == "$RUNNER_TEMP/"* && "$pipeline" == "$RUNNER_TEMP/"* ]]
[[ ! -e "$out" && ! -L "$out" ]]
mkdir "$out"
test -x "$python"
test "$( "$node" --version )" = v24.24.0
test ! -e "$node_root/lib/node_modules/npm"
"$python" -I -B - "$pipeline/evidence/summary.json" <<'PY'
import json,sys
from pathlib import Path
s=json.loads(Path(sys.argv[1]).read_text())
assert s["status"]=="PASS" and not s["errors"]
for label in ("minimal-node","independent-bootstrap","direct-arborist-audit","cold-cache","locked-build-ts","locked-release"):
    assert s["stages"][label]["status"]=="PASS",label
assert s["stages"]["locked-build-ts"]["stage_verified"]
assert s["stages"]["locked-build-ts"]["native_builds"]==4
assert s["stages"]["direct-arborist-audit"]["zero_candidate_scopes"]==6
print("LOCKED_PIPELINE_CI_INPUTS PASS")
PY
mkdir "$out/bin"
for x in npm npx; do
    printf '#!/bin/sh\nprintf "FULL_NPM_CLI_FORBIDDEN_IN_CI\\n" >&2\nexit 99\n' > "$out/bin/$x"
    chmod 700 "$out/bin/$x"
done
export PATH="$out/bin:$node_root/bin:$(dirname "$python"):/usr/bin:/bin"
export PYTHONPATH="$repo" PYTHONDONTWRITEBYTECODE=1
cd "$work"
test -f dist/main.js
test -f "$repo/nni_node/main.js"
"$node" - <<'JS'
const assert=require('node:assert/strict');
const fs=require('node:fs');
const lock=require('./package-lock.json');
let full=0,prod=0;
for(const [loc,pkg] of Object.entries(lock.packages)){
  if(!loc)continue;
  assert.equal(JSON.parse(fs.readFileSync(loc+'/package.json')).version,pkg.version);
  full++;
  const target='../../nni_node/'+loc+'/package.json';
  if(pkg.dev)assert.ok(!fs.existsSync(target),loc);
  else {assert.equal(JSON.parse(fs.readFileSync(target)).version,pkg.version,loc);prod++;}
}
assert.equal(full,527);assert.equal(prod,193);
JS
# Only loopback is available; namespace creation is privileged, test code is not.
# The explicit environment contains no GitHub credentials or inherited secrets.
isolated() {
    local label=$1 seconds=$2; shift 2
    local h="$out/$label-home" t="$out/$label-tmp" fixture=none
    if [[ "$label" == ipv4-route ]]; then fixture=ipv4-route; fi
    mkdir "$h" "$t"
    sudo timeout --kill-after=10s "${seconds}s" unshare --net --pid --fork --mount-proc --kill-child -- \
      /bin/bash -c '
        set -euo pipefail
        /usr/sbin/ip link set lo up
        test "$(/usr/sbin/ip -o link show | wc -l)" = 1
        test -z "$(/usr/sbin/ip -4 route show default)"
        test -z "$(/usr/sbin/ip -6 route show default)"
        uid=$1; gid=$2; fixture=$3; shift 3
        if [[ "$fixture" == ipv4-route ]]; then
          /usr/sbin/ip -4 route add 192.0.2.0/32 dev lo src 127.0.0.1
          /usr/sbin/ip -4 route get 192.0.2.0 | grep -Eq "dev lo .*src 127[.]0[.]0[.]1"
          test "$(/usr/sbin/ip -o link show | wc -l)" = 1
          test -z "$(/usr/sbin/ip -4 route show default)"
          test -z "$(/usr/sbin/ip -6 route show default)"
        else
          test "$fixture" = none
        fi
        exec /usr/bin/setpriv --reuid "$uid" --regid "$gid" --clear-groups --no-new-privs \
          /usr/bin/env -i "$@"
      ' bash "$(id -u)" "$(id -g)" "$fixture" \
      "HOME=$h" "TMPDIR=$t" "PATH=$PATH" "LANG=C.UTF-8" "LC_ALL=C.UTF-8" \
      "PYTHONPATH=$repo" PYTHONDONTWRITEBYTECODE=1 "NNI_TEST_HOME=$h" "NNI_TEST_PYTHON=$python" \
      CI_CHECK_FAIL=ssh2 "$@"
}
rc=0
echo "STAGE lint-launcher-durable"
isolated lint 300 "$node" node_modules/eslint/bin/eslint.js . --ext .ts --max-warnings=0 || rc=1
isolated launcher 90 "$node" --test test/run.test.js || rc=1
# Exercise the upgraded nyc/Mocha integration and real TS coverage, in the same
# loopback-only sandbox. All existing per-file and HPO gates remain mandatory.
echo "STAGE coverage-compatibility"
if isolated coverage 300 "$node" test/run.js nyc --temp-dir "$out/coverage-raw" \
    --report-dir "$out/coverage" --reporter=json --reporter=cobertura --reporter=text-summary \
    "$node" node_modules/mocha/bin/mocha.js test/common/execCommand.test.ts; then
    "$python" -I -B - "$out/coverage" <<'PY' || rc=1
import json
from pathlib import Path
import sys
import xml.etree.ElementTree as ET
root = Path(sys.argv[1])
report = json.loads((root / "coverage-final.json").read_text())
matches = [v for k, v in report.items() if k.endswith("/common/exec_command.ts")]
assert len(matches) == 1 and any(v > 0 for v in matches[0]["s"].values()), "missing executed TS coverage"
xml = ET.parse(root / "cobertura-coverage.xml").getroot()
assert xml.tag == "coverage" and int(xml.attrib["lines-covered"]) > 0, "empty Cobertura coverage"
print("COVERAGE_COMPATIBILITY PASS")
PY
else
    rc=1
fi
mkdir "$out/durable"
isolated durable 3000 "$python" -I -B test/integration/httpMigration/run.py "$node" "$out/durable" || rc=1

# Run repository tests in separate isolated processes to avoid shared global state.
# import_all is a coverage-only import shim, not a test. The existing Kubeflow
# test silently returns without a real cluster; keep live applicability OPEN.
index=0
while IFS= read -r -d '' file; do
    case "$file" in
      test/core/import_all.test.ts) echo "Coverage-only shim: $file"; continue;;
      test/training_service/kubeflowTrainingService.test.ts)
        echo "LIVE_CLUSTER_REQUIRED (not counted): $file"; continue;;
    esac
    index=$((index+1))
    label=$(printf 'suite-%03d' "$index")
    if [[ "$file" == test/common/getIpv4Address.test.ts ]]; then label=ipv4-route; fi
    echo "SUITE $label $file"
    status=0
    isolated "$label" 360 "$node" test/run.js mocha "$file" > "$out/$label.stdout" 2> "$out/$label.stderr" || status=$?
    cat "$out/$label.stdout" "$out/$label.stderr"
    printf '%s\t%s\t%s\n' "$label" "$file" "$status" >> "$out/suites.tsv"
    echo "SUITE_EXIT $label $status"
    if [[ "$status" != 0 ]]; then rc=1; fi
    plain=$(sed -E 's/\x1B\[[0-9;]*m//g' "$out/$label.stdout")
    if ! grep -Eq '[1-9][0-9]* passing' <<< "$plain" ||
       grep -Eq '[1-9][0-9]* (pending|failing)' <<< "$plain"; then rc=1; fi
done < <(find test -type f -name '*.test.ts' -print0 | sort -z)

cd "$repo"
echo "STAGE real-hpo"
isolated real-hpo 300 "$python" "$work/test/integration/httpMigration/hpo-smoke.py" "$out/hpo" || rc=1
git diff --exit-code
printf 'Manager suite files executed: %s\n' "$index"
echo "Source CI and prior separately accepted wheel/browser scope; live provider/cluster/storage applicability remains open."
exit "$rc"
