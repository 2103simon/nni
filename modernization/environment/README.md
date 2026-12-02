# Local compatibility environments

This Poetry 2.x project is an environment harness only. NNI continues to use its existing root setup.py and setup_ts.py until WP01 evaluates packaging. The empty dependency list is intentional: diagnostic pip installs reproduce original NNI requirements instead of prematurely imposing a universal Poetry lock.

## Initial setup (Linux, Python 3.14.4)

From a clean checkout of the modernization branch, in a shell without an active virtual environment:

```bash
git status --short
git rev-parse HEAD
uname -sm
cat /etc/os-release
ldd --version | head -n 1
cd modernization/environment
poetry config virtualenvs.create true --local
poetry config virtualenvs.in-project false --local
poetry config virtualenvs.options.system-site-packages false --local
poetry config virtualenvs.options.no-pip false --local
poetry env use /usr/bin/python3.14
poetry env list --full-path
poetry run python --version
poetry run python -c 'import sys; print(sys.executable); assert sys.prefix != sys.base_prefix'
poetry run python -m pip --version
poetry run python -m pip list
```

If an activated environment is detected or the isolation assertion fails, stop and fix isolation before installing anything. The local poetry.toml is ignored by Git.

## First dependency probe (WP00-03)

Stay in modernization/environment. This first dry run tests original core dependency resolution without installing NNI or building its manager. Pip may download packages or prepare metadata (including executing dependency build hooks in isolated build environments), so use a trusted package index and inspect unexpected sources.

```bash
mkdir -p diagnostics
poetry run python -m pip install --dry-run --ignore-installed \
    --report diagnostics/py314-required.json \
    -r ../../dependencies/required.txt
```

Record the full error or success summary and exit code. The report is local and is produced on success; do not commit raw logs or reports without sanitizing. Do not alter requirements or install legacy setup/development/extras at this stage. A successful dry run is not an installation or runtime test.

## Multiple Python versions

Once additional interpreters are installed, select them using their actual executable paths:

```bash
poetry env use python3.11
poetry run python --version
poetry env list --full-path
poetry env use /usr/bin/python3.14
```

Poetry normally maintains separate cached environments for each Python minor version. These environments share a checkout, not installed packages. For simultaneous source builds or destructive clean steps, use separate Git worktrees because generated assets such as nni_node and toolchain are shared. For clean reruns, inspect existing environments and create a fresh one deliberately; never remove an environment with user data without permission.

## Core regression suite

The maintained runner is the same entry point used by B01 source CI. With the existing core requirements and pytest==9.2.0 installed, run:

```bash
poetry env use /usr/bin/python3.14
poetry run python run_core_tests.py
poetry env use 3.11
poetry run python run_core_tests.py
```

The runner uses the checkout's source code, propagates pytest's exit status, overrides the old coverage addopts and treats RuntimeWarnings as errors. No manager, Node or optional ML frameworks needed. It intentionally does not install dependencies or build NNI.

## Reproducibility

Record exact HEAD, interpreter, OS/architecture, pip version, command, exit code, and resolved dependency versions (pip freeze after actual installs) in WP00 or the relevant work package. Pip-installed dependencies are not recorded in Poetry's lockfile. Do not run poetry sync against a diagnostic environment unless deliberately resetting it. Later decide whether tested constraints or separate locked dependency groups are appropriate. No dependency or compatibility claim follows from the harness alone.

Node/npm are not required for this first probe; see WP04 before building manager assets.
