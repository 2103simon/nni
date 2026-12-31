# Run the modernized NNI core

[NNI 4.0.0](https://github.com/2103simon/nni/releases/tag/v4.0.0) is the independent fork release published 2026-12-31. See
[approved support](SUPPORT.md) for ordinary CPython 3.11–3.15 on Ubuntu 24.04
Linux x86_64. No GPU framework or Docker installation is needed for this local
CPU example. No GitHub login or source checkout is required.

## Install the public release

In a fresh directory, select the ZIP matching your Python **minor version**.
The following uses Python 3.12, independently tested on 3.12.3. Replace both
`minor` and the interpreter consistently for 3.11, 3.13, 3.14 or 3.15.
Ensure Python venv support, curl, unzip and sha256sum are available.

```bash
set -euo pipefail
minor=3.12
base=https://github.com/2103simon/nni/releases/download/v4.0.0
bundle=nni-4.0.0-linux-x86_64-cpython-$minor.zip
wheel=nni-4.0.0-py3-none-linux_x86_64.whl
curl -q --fail --location "$base/SHA256SUMS" -o SHA256SUMS
curl -q --fail --location "$base/$bundle" -o "$bundle"
awk -v file="$bundle" '$2 == file' SHA256SUMS | sha256sum -c -
unzip "$bundle" -d distribution
(cd distribution && sha256sum -c SHA256SUMS)
python$minor -m venv .venv
source .venv/bin/activate
python -m pip install "distribution/$wheel"
python -m pip check
python -c 'import importlib.metadata; assert importlib.metadata.version("nni") == "4.0.0"'
nnictl --help
```

Compare the inner wheel digest with the exact independently qualified hashes in
[publication evidence](PUBLICATION-4.0.0.md). The five wheels have identical
filenames but different bytes: do not substitute another minor's bundle.
Checksums and qualification receipts are unsigned, not a signed attestation.
Fresh dependency resolution may differ from qualified inventories. No fork
PyPI publication is made; do not substitute `pip install nni`. Use a new venv,
back up old experiments and load only trusted serialized data.

## Historical development build from source (not needed for installation)

Use a disposable clean checkout and a virtual environment outside that checkout.
Install the required system prerequisites in [locked build instructions](environment/LOCKED-TOOLCHAIN.md).
For Ubuntu 24.04, Python 3.14, and a fresh absolute output directory:

    git clone --branch modernization/python-compatibility \
      https://github.com/2103simon/nni.git nni-modern
    python3.14 -m venv nni-build-venv
    source nni-build-venv/bin/activate
    cd nni-modern
    python -I -B modernization/environment/bootstrap_pip.py
    python -m pip install -r dependencies/setup.txt
    NNI_RELEASE=999.0.1 NNI_LOCKED_OUTPUT="$PWD/../nni-build-evidence" python setup.py build_ts
    NNI_RELEASE=999.0.1 python -m pip wheel --no-deps --wheel-dir ../nni-wheels .
    deactivate
    python3.14 -m venv ../nni-run-venv
    source ../nni-run-venv/bin/activate
    cd ..
    python -I -B nni-modern/modernization/environment/bootstrap_pip.py
    python -m pip install nni-wheels/nni-999.0.1-py3-none-linux_x86_64.whl
    python -m pip check
    nnictl --help

The test version 999.0.1 is not release authorization. No legacy npm fallback,
manylinux, native Windows or cross-platform claim. Keep the build receipts.

## A minimal local CPU experiment

In a fresh directory with the runtime virtual environment active, create
`trial.py`:

    import nni

    p = nni.get_next_parameter()
    nni.report_final_result((p["x"] - 2) ** 2)

Create `experiment.py`:

    import sys
    import shlex
    from nni.experiment import Experiment

    exp = Experiment("local")
    exp.config.experiment_name = "modern-nni-quickstart"
    exp.config.trial_command = shlex.quote(sys.executable) + " trial.py"
    exp.config.trial_code_directory = "."
    exp.config.search_space = {"x": {"_type": "choice", "_value": [0, 1, 2, 3, 4, 5]}}
    exp.config.tuner.name = "GridSearch"
    exp.config.tuner.class_args = {"optimize_mode": "minimize"}
    exp.config.trial_concurrency = 1
    exp.config.max_trial_number = 6

    try:
        assert exp.run(8080) is True
        assert exp.get_status() == "DONE"
        jobs = exp.list_trial_jobs()
        assert len(jobs) == 6 and all(j.status == "SUCCEEDED" for j in jobs)
        results = exp.export_data()
        assert sorted((r.parameter["x"], r.value) for r in results) == [
            (x, (x - 2) ** 2) for x in range(6)
        ]
        best = min(results, key=lambda row: row.value)
        print(best.parameter, best.value)
    finally:
        exp.stop()

Run with `python experiment.py`; expect six trials and best x=2, metric 0.
The local dashboard is available at http://localhost:8080 while the manager
is running. Use an unused port if 8080 is occupied. No new browser interaction
qualification is implied by this example. Treat serialized experiment data as
trusted input only.
