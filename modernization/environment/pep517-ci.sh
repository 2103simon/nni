#!/usr/bin/env bash
# Existing runner isolation policy: only loopback, then drop privileges.
set -euo pipefail
root="${PEP517_ROOT:?}"
version="${NNI_CANDIDATE_VERSION:-999.0.0}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
repo=$(git rev-parse --show-toplevel)
cd "$repo"
p="$root/venv/bin/python"
runtime="$RUNNER_TEMP/nni-manager-python/bin/python"
offline() {
    sudo timeout --kill-after=10s 600s unshare --net --pid --fork --mount-proc --kill-child -- \
      /bin/bash -c '
        set -euo pipefail
        /usr/sbin/ip link set lo up
        test "$(/usr/sbin/ip -o link show | wc -l)" = 1
        uid=$1; gid=$2; shift 2
        exec /usr/bin/setpriv --reuid "$uid" --regid "$gid" --clear-groups --no-new-privs \
          /usr/bin/env -i "$@"
      ' bash "$(id -u)" "$(id -g)" \
      "HOME=$root/home" "PATH=$root/venv/bin:/usr/bin:/bin" LANG=C.UTF-8 LC_ALL=C.UTF-8 \
      PYTHONDONTWRITEBYTECODE=1 PIP_DISABLE_PIP_VERSION_CHECK=1 \
      "NNI_CONFIG_DIR=$root/config" "NNI_CANDIDATE_VERSION=$version" "$@"
}
case "$1" in
metadata)
    test ! -e nni_node
    offline "$p" -m pip --isolated install --dry-run --ignore-installed --no-deps --no-index \
      --find-links "$root/inputs" --report "$root/dev-metadata.json" .
    offline NNI_RELEASE="$version" "$p" -m pip --isolated install --dry-run --ignore-installed --no-deps \
      --no-index --find-links "$root/inputs" --report "$root/release-metadata.json" .
    offline "$p" -I -B modernization/environment/check_pep517.py metadata "$root"
    mkdir "$root/negative"
    if offline NNI_RELEASE="$version" "$p" -m pip --isolated wheel --no-deps --no-index \
      --find-links "$root/inputs" --wheel-dir "$root/negative" . >"$root/negative.log" 2>&1; then
        cat "$root/negative.log"; exit 1
    fi
    grep -F 'locked stage receipt missing' "$root/negative.log" || { cat "$root/negative.log"; exit 1; }
    test -z "$(find "$root/negative" -name '*.whl' -print)"
    echo PEP517_UNSEALED_WHEEL_REJECTED
    ;;
wheel)
    # ci-final.sh has already checked the complete accepted build receipt.
    offline "$p" -B -c 'import os; from pathlib import Path; from modernization.environment.locked_packaging import seal_stage, require_stage, MARKER; v=os.environ["NNI_CANDIDATE_VERSION"]; print(require_stage(v) if Path(MARKER).exists() else seal_stage(Path.cwd(), v))'
    mkdir "$root/wheels"
    offline NNI_RELEASE="$version" "$p" -m pip --isolated wheel --no-deps --no-index \
      --find-links "$root/inputs" --wheel-dir "$root/wheels" .
    offline "$p" -I -B modernization/environment/check_pep517.py wheel "$root/wheels"
    offline "$runtime" -m pip --isolated install --no-index --no-deps "$root/wheels"/nni-*.whl
    offline "$runtime" -m pip check
    cd "$root"
    offline "$runtime" -I -B -c 'import nni, pathlib, sys; assert nni.__version__==__import__("os").environ["NNI_CANDIDATE_VERSION"]; assert pathlib.Path(nni.__file__).resolve().is_relative_to(pathlib.Path(sys.prefix)); print("PEP517_INSTALLED_IMPORT PASS", nni.__version__)'
    offline "$runtime" -I -m nni.tools.nnictl.nnictl --help
    mkdir "$root/config"
    offline "$runtime" -I -B "$repo/ts/nni_manager/test/integration/httpMigration/hpo-smoke.py" "$root/installed-hpo"
    echo PEP517_INSTALLED_HPO PASS
    offline "$runtime" -I -B "$repo/ts/nni_manager/test/integration/httpMigration/local-lifecycle.py" "$root/local-lifecycle"
    ;;
*) exit 2;;
esac
