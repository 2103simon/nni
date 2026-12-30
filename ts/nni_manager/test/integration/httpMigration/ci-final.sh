#!/usr/bin/env bash
# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.
# CI-only disposable source checkout; never execute on a maintainer checkout.
set -euo pipefail
[[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_OS:-}" == Linux ]]
repo=$(git rev-parse --show-toplevel)
work="$repo/ts/nni_manager"
node_root="$repo/toolchain/modernization/node-v24.23.0-linux-x64"
node="$node_root/bin/node"
npm="$node_root/lib/node_modules/npm/bin/npm-cli.js"
python="${NNI_FINAL_PYTHON:?}"
out="${NNI_FINAL_OUTPUT:?}"
[[ "$out" == "$RUNNER_TEMP/"* && "$python" == "$RUNNER_TEMP/"* ]]
[[ ! -e "$out" && ! -L "$out" ]]
mkdir "$out"
test -x "$python"
test "$("$node" --version)" = v24.23.0
test "$("$node" "$npm" --version)" = 11.21.3
export PATH="$node_root/bin:$(dirname "$python"):/usr/bin:/bin"
export PYTHONPATH="$repo" PYTHONDONTWRITEBYTECODE=1
export npm_config_registry=https://registry.npmjs.org/ npm_config_cache="$out/npm-cache"
touch "$out/user.npmrc" "$out/global.npmrc"
export npm_config_userconfig="$out/user.npmrc" npm_config_globalconfig="$out/global.npmrc"
export npm_config_fund=false npm_config_update_notifier=false
export npm_config_strict_peer_deps=true npm_config_legacy_peer_deps=false npm_config_force=false
export npm_config_ignore_scripts=true
cd "$work"
test ! -e node_modules
test ! -e dist
git rev-parse HEAD
sha256sum package.json package-lock.json
# All remote package retrieval is script-disabled; native execution is separate.
"$node" "$npm" ci --ignore-scripts --no-audit --no-fund --strict-peer-deps
"$node" "$npm" ls --all --json > "$out/full-graph.json"
# Confirm exact lock identities and allowable install hooks before executing any.
"$node" - <<'JS'
const assert=require('node:assert/strict');
const lock=require('./package-lock.json');
const hooks=Object.entries(lock.packages).filter(([,v])=>v.hasInstallScript).map(([k,v])=>[k,v.version]);
assert.deepEqual(hooks,[['node_modules/cpu-features','0.0.4'],['node_modules/ssh2','1.11.0']]);
assert.equal(require('./node_modules/cpu-features/package.json').scripts.install,'node buildcheck.js > buildcheck.gypi && node-gyp rebuild');
assert.equal(require('./node_modules/ssh2/package.json').scripts.install,'node install.js');
assert.ok(!require('node:fs').existsSync('node_modules/fsevents'));
const fs=require('node:fs');
for (const [loc,v] of Object.entries(lock.packages)) {
  if (!loc) continue;
  const installed=JSON.parse(fs.readFileSync(loc+'/package.json','utf8'));
  assert.equal(installed.version,v.version,loc);
}
JS
cat > "$out/native-shell" <<'SH'
#!/bin/bash
set -euo pipefail
fail() { printf "Native lifecycle guard rejected: %s\n" "$1" >&2; exit 99; }
[[ "$#" == 2 && "$1" == -c && "${npm_lifecycle_event:-}" == install ]] || fail invocation
case "$PWD" in
  "$NNI_NATIVE_WORK/node_modules/cpu-features") [[ "$2" == 'node buildcheck.js > buildcheck.gypi && node-gyp rebuild' ]] || fail cpu-features-command;;
  "$NNI_NATIVE_WORK/node_modules/ssh2") [[ "$2" == 'node install.js' ]] || fail ssh2-command;;
  *) fail lifecycle-directory;;
esac
bundled="$NNI_NATIVE_NODE_ROOT/lib/node_modules/npm/node_modules"
shim="$bundled/@npmcli/run-script/lib/node-gyp-bin/node-gyp"
gyp="$bundled/node-gyp/bin/node-gyp.js"
test -x "$shim" && test -f "$gyp" || fail missing-bundled-toolchain
printf "Native lifecycle %s: npm-provided node=%s node-gyp=%s config=%s\n" "${PWD##*/}" "$(command -v node || true)" "$(command -v node-gyp || true)" "${npm_config_node_gyp:-unset}"
[[ -n "${npm_config_node_gyp:-}" ]] || fail missing-npm-node-gyp
[[ "$(realpath -e "$npm_config_node_gyp")" == "$(realpath -e "$gyp")" ]] || fail npm-node-gyp-identity
# npm prepends project .bin directories to PATH. Select only the verified bundled
# shim, pinned Node and system build tools for the two authorized commands.
export PATH="$(dirname "$shim"):$NNI_NATIVE_NODE_ROOT/bin:/usr/bin:/bin"
[[ "$(realpath -e "$(command -v node)")" == "$(realpath -e "$NNI_NATIVE_NODE")" ]] || fail node-identity
[[ "$(realpath -e "$(command -v node-gyp)")" == "$(realpath -e "$shim")" ]] || fail bundled-shim-identity
printf "Native lifecycle %s: verified bundled Node and node-gyp\n" "${PWD##*/}"
export npm_package_config_node_gyp_nodedir="$NNI_NATIVE_NODE_ROOT"
export npm_package_config_node_gyp_python=/usr/bin/python3
printf '%s\t%s\n' "${PWD##*/}" "$2" >> "$NNI_NATIVE_LOG"
exec /bin/sh "$@"
SH
chmod 700 "$out/native-shell"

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
      "NNI_NATIVE_WORK=$PWD" "NNI_NATIVE_NODE=$node" "NNI_NATIVE_NODE_ROOT=$node_root" "NNI_NATIVE_LOG=$out/$label-lifecycle.tsv" \
      "npm_config_cache=$out/npm-cache" "npm_config_userconfig=$out/user.npmrc" "npm_config_globalconfig=$out/global.npmrc" \
      npm_config_offline=true npm_config_audit=false npm_config_fund=false npm_config_update_notifier=false \
      "npm_package_config_node_gyp_nodedir=$node_root" npm_package_config_node_gyp_python=/usr/bin/python3 \
      CI_CHECK_FAIL=ssh2 "$@"
}
rebuild() {
    local label=$1
    isolated "$label" 900 "$node" "$npm" rebuild cpu-features ssh2 --offline --foreground-scripts \
      --ignore-scripts=false --no-audit --no-fund --script-shell="$out/native-shell"
    test "$(wc -l < "$out/$label-lifecycle.tsv")" = 2
    test "$(cut -f1 "$out/$label-lifecycle.tsv" | sort | tr '\n' ' ')" = 'cpu-features ssh2 '
    isolated "$label-load" 60 "$node" -e '
      const assert=require("node:assert/strict");
      assert.ok(require("cpu-features")());
      require("ssh2");
      for (const p of ["cpu-features/build/Release/cpufeatures.node","ssh2/lib/protocol/crypto/build/Release/sshcrypto.node"]) {
        const f=require.resolve(p.replace(/^(cpu-features|ssh2)\//,"./node_modules/$1/"));
        require(f);
        assert.ok(require.cache[f]);
      }
    '
}
echo "STAGE full-native"
rebuild full-native
"$node" "$npm" ls --all --json > "$out/full-graph-after-native.json"
echo "STAGE manager-build"
isolated build 420 "$node" node_modules/typescript/bin/tsc --project tsconfig.json --noEmitOnError --incremental false --pretty false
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

# Clean, distinct production-only install, with no inherited dev modules.
prod="$out/production"
mkdir "$prod"
cp package.json package-lock.json "$prod/"
cd "$prod"
"$node" "$npm" ci --omit=dev --ignore-scripts --no-audit --no-fund --strict-peer-deps
echo "STAGE production-native"
rebuild production-native
"$node" "$npm" ls --all --omit=dev --json > "$out/production-graph.json"
# Staging for actual Python/HPO tests, not an installed wheel or WebUI build.
cp -a "$work/dist/." "$prod/"
cp -a "$work/config" "$prod/config"
cp "$node" "$prod/node"
test ! -e "$repo/nni_node"
mkdir "$repo/nni_node"
printf '"""Source CI manager stage, not a wheel."""\n' > "$repo/nni_node/__init__.py"
for path in "$prod"/*; do ln -s "$path" "$repo/nni_node/${path##*/}"; done
cd "$repo"
echo "STAGE real-hpo"
isolated real-hpo 300 "$python" "$work/test/integration/httpMigration/hpo-smoke.py" "$out/hpo" || rc=1
git diff --exit-code
printf 'Manager suite files executed: %s\n' "$index"
echo "D.6e installed wheel, WebUI and live provider/cluster/storage applicability are not claimed."
exit "$rc"
