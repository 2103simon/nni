# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

"""Run the dependency-light modernization regression suite from any directory."""

import os
from pathlib import Path
import subprocess
import sys


ROOT = Path(__file__).resolve().parents[2]
TEST_FILES = (
    'test/ut/experiment/test_config_base.py',
    'test/ut/experiment/test_exp_config.py',
    'test/ut/experiment/test_search_space.py',
    'test/ut/experiment/test_modern_lifecycle.py',
    'test/ut/sdk/test_hpo_formatting.py',
    'test/ut/sdk/test_hpo_dedup.py',
    'test/ut/sdk/test_hpo_validation.py',
    'test/ut/tools/nnictl/test_distribution_metadata.py',
    'test/ut/sdk/test_gridsearch_tuner.py',
    'test/ut/sdk/test_native_hpo_tuners.py',
    'test/ut/sdk/test_modern_numeric_tuners.py',
    'test/ut/sdk/test_tpe_categorical_history.py',
    'test/ut/tools/test_node_toolchain.py',
    'test/ut/tools/nnictl/test_config_utils.py',
    'test/ut/tools/nnictl/test_registry_lock.py',
    'test/ut/tools/nnictl/test_registry_lock_ownership.py',
    'test/ut/tools/nnictl/test_registry_json.py',
    'test/ut/tools/nnictl/test_registry_publication.py',
    'test/ut/tools/nnictl/test_launcher_cleanup.py',
)


def main():
    # Match the previously validated source-checkout invocation. Use the
    # caller's interpreter and the same working directory on local and CI runs.
    workdir = ROOT / 'modernization' / 'environment'
    env = dict(os.environ)
    env['PYTHONPATH'] = str(ROOT)
    command = [
        sys.executable, '-m', 'pytest', '-o', 'addopts=',
        '-W', 'error::RuntimeWarning', '-v',
        *(str(ROOT / path) for path in TEST_FILES),
    ]
    print(f'Core regression suite: Python {sys.version.split()[0]}', flush=True)
    return subprocess.run(command, cwd=workdir, env=env).returncode


if __name__ == '__main__':
    sys.exit(main())
