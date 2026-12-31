# Run the modernized NNI core

This is the integration branch, not an authorized public release. See
[approved support](SUPPORT.md) for ordinary CPython 3.11–3.15 and Linux x86_64.
No GPU framework or Docker installation is needed for this local CPU example.

## Use a CI qualification wheel

The five PR #30 [qualification artifacts](https://github.com/2103simon/nni/actions/runs/52968173771)
expire January 14, 2027. For example, with Python 3.14 and an authenticated
GitHub CLI, in a fresh directory:

    gh run download 52968173771 --repo 2103simon/nni \
      --name nni-linux-x86_64-py3.14-qualification --dir qualification
    (cd qualification && sha256sum -c SHA256SUMS)
    python3.14 -m venv .venv
    source .venv/bin/activate
    python -m pip install qualification/nni-999.0.0-py3-none-linux_x86_64.whl
    python -m pip check
    nnictl --help

Compare the wheel digest with the independent CI receipt in PR #30; the
included checksum alone is not a signed attestation. Fresh pip resolution can
differ from the qualified inventory. Do not distribute these test wheels as
production releases. If expired, use the source-build route below.

## Build from source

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
        exp.run(8080)
        results = exp.export_data()
        assert len(results) == 6
        best = min(results, key=lambda row: row.value)
        print(best.parameter, best.value)
    finally:
        exp.stop()

Run with `python experiment.py`; expect six trials and best x=2, metric 0.
The local dashboard is available at http://localhost:8080 while the manager
is running. Use an unused port if 8080 is occupied. No new browser interaction
qualification is implied by this example. Treat serialized experiment data as
trusted input only.
