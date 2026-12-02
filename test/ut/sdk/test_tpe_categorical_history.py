# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

"""Regression tests for empty categorical history partitions (F03-08)."""

import numpy as np
import pytest

import nni
from nni.algorithms.hpo.tpe_tuner import (
    Record, TpeArguments, TpeTuner, split_history, suggest_categorical,
)


pytestmark = pytest.mark.filterwarnings('error::RuntimeWarning')


@pytest.mark.parametrize('kind, values, expected', [
    ('choice', ['a', 'b', 'c'], {'a', 'b', 'c'}),
    ('randint', [10, 13], {10, 11, 12}),
])
def test_one_record_categorical_history(kind, values, expected):
    # Reproduce the reported transition to model-based sampling after
    # one completed trial, then exhaust the finite search space.
    tuner = TpeTuner(seed=123, tpe_args={
        'n_startup_jobs': 1,
        'constant_liar_type': None,
    })
    tuner.update_search_space({'x': {'_type': kind, '_value': values}})
    seen = set()
    for trial_id in range(len(expected)):
        params = tuner.generate_parameters(trial_id)
        assert params['x'] in expected
        assert params['x'] not in seen
        seen.add(params['x'])
        tuner.receive_trial_result(trial_id, params, float(trial_id + 1))
        tuner.trial_end(trial_id, True)
    assert seen == expected
    with pytest.raises(nni.NoMoreTrialError):
        tuner.generate_parameters(len(expected))


@pytest.mark.parametrize('history, gamma, expected_below, expected_above', [
    ([], 0.25, [], []),
    ([Record(1, 0.5)], 0.25, [1], []),
    ([Record(1, 0.5)], 0.0, [], [1]),
], ids=['no-history', 'no-bad-observations', 'no-good-observations'])
def test_empty_categorical_partitions(history, gamma, expected_below, expected_above):
    args = TpeArguments(gamma=gamma, prior_weight=1.0)
    below, above = split_history(args, history, dtype=np.intp)
    assert below.dtype == above.dtype == np.dtype(np.intp)
    assert below.tolist() == expected_below
    assert above.tolist() == expected_above

    # A positive prior defines valid probabilities even with no observations.
    result = suggest_categorical(args, np.random.default_rng(123), history, 3)
    assert result in [0, 1, 2]


def test_continuous_history_preserves_fractional_values():
    args = TpeArguments()
    history = [Record(1.75, 4.0), Record(-0.25, 1.0), Record(0.125, 3.0)]
    below, above = split_history(args, history)
    assert below.tolist() == [-0.25]
    assert above.tolist() == [0.125, 1.75]
    assert np.issubdtype(below.dtype, np.floating)
    assert np.issubdtype(above.dtype, np.floating)
