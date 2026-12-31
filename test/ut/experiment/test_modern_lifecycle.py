# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.
"""Dependency-light local experiment lifecycle and serialization regression controls."""
from unittest.mock import Mock, patch

import numpy as np
import pytest

import nni
from nni.experiment import Experiment
from nni.experiment.experiment import RunMode
from nni.runtime import log


@pytest.mark.parametrize("error", [RuntimeError("startup failure"), KeyboardInterrupt()])
def test_start_failure_closes_log_and_does_not_register_exit(tmp_path, error):
    exp = Experiment("local")
    path = tmp_path / "experiment.log"
    log.start_experiment_logging(exp.id, path, "info")
    handler = log._handlers[exp.id]
    try:
        with patch.object(exp, "_start_logging"), patch.object(exp, "_start_nni_manager", side_effect=error), \
                patch("nni.experiment.experiment.atexit.register") as register:
            with pytest.raises(type(error)) as caught:
                exp.start(12345)
            assert caught.value is error
            register.assert_not_called()
        assert exp.id not in log._handlers
        assert handler.stream is None
        assert exp._proc is None and exp.port is None
    finally:
        log.stop_experiment_logging(exp.id)


@pytest.mark.parametrize("mode", [RunMode.Background, RunMode.Foreground, RunMode.Detach])
def test_exit_registration_only_after_success(mode):
    exp = Experiment("local")
    with patch.object(exp, "_start_logging"), patch.object(exp, "_start_nni_manager") as launch, \
            patch("nni.experiment.experiment.atexit.register") as register:
        launch.side_effect = lambda *a: register.assert_not_called()
        exp.start(12345, run_mode=mode)
        assert register.call_count == int(mode is not RunMode.Detach)


def test_checkpoint_failure_still_attempts_all_cleanup():
    exp = Experiment("local")
    primary = RuntimeError("checkpoint failure")
    with patch.object(exp, "save_checkpoint", side_effect=primary), \
            patch.object(exp, "_stop_nni_manager", side_effect=OSError("stop failure")) as stop, \
            patch.object(exp, "_stop_logging") as logs:
        with pytest.raises(RuntimeError) as caught:
            exp.stop()
        assert caught.value is primary
        stop.assert_called_once_with()
        logs.assert_called_once_with()
        assert any("stop failure" in note for note in primary.__notes__)


def test_stop_logging_is_idempotent(tmp_path):
    exp = Experiment("local")
    log.start_experiment_logging(exp.id, tmp_path / "experiment.log", "info")
    handler = log._handlers[exp.id]
    try:
        log.stop_experiment_logging(exp.id)
        log.stop_experiment_logging(exp.id)
        assert handler.stream is None
        assert exp.id not in log._handlers
    finally:
        log.stop_experiment_logging(exp.id)


def test_serialization_round_trip_without_frameworks():
    # Trusted same-interpreter data only. No cross-version pickle guarantee.
    value = {"array": np.arange(6, dtype=np.int64).reshape(2, 3),
             "scalar": np.float64(1.25), "nested": [None, True, {"x": "text"}]}
    restored = nni.load(nni.dump(value))
    np.testing.assert_array_equal(restored["array"], value["array"])
    assert restored["array"].dtype == value["array"].dtype
    assert restored["scalar"] == value["scalar"]
    assert restored["nested"] == value["nested"]
    offset = 4
    function = lambda x: x + offset
    assert nni.load(nni.dump(function))(3) == 7
