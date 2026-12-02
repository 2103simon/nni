# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

import math

import pytest

import nni
from nni.algorithms.hpo.gridsearch_tuner import GridSearchTuner, _cdf_inverse
from nni.common.hpo_utils import format_search_space


# Numerical warnings in these tests are failures, not suppressed warnings.
pytestmark = pytest.mark.filterwarnings('error::RuntimeWarning')


@pytest.mark.parametrize('kind, values, expected', [
    ('normal', [1.25, 0], 1.25),
    ('qnormal', [1.3, 0, 0.5], 1.5),
    ('lognormal', [math.log(4), 0], 4.0),
    ('qlognormal', [math.log(5.2), 0, 2], 6.0),
])
def test_zero_variance_normal(kind, values, expected):
    space = {'x': {'_type': kind, '_value': values}}
    spec = format_search_space(space)[('x',)]

    # Endpoint evaluations are required during grid initialization.
    # The inverse CDF is in the formatted (possibly logarithmic) domain.
    for probability in (0.0, 0.25, 0.5, 0.75, 1.0):
        assert _cdf_inverse(probability, spec) == spec.mu

    # Exercise the public tuner path, including deformatting and exhaustion.
    tuner = GridSearchTuner()
    tuner.update_search_space(space)
    assert tuner.generate_parameters(0) == {'x': pytest.approx(expected)}
    with pytest.raises(nni.NoMoreTrialError):
        tuner.generate_parameters(1)


@pytest.mark.parametrize('kind', ['normal', 'qnormal', 'lognormal', 'qlognormal'])
def test_positive_variance_inverse_cdf(kind):
    values = [1.25, 0.5]
    if kind.startswith('q'):
        values.append(0.1)
    spec = format_search_space({'x': {'_type': kind, '_value': values}})[('x',)]

    # A nondegenerate normal distribution still has infinite endpoints.
    assert _cdf_inverse(0.0, spec) == -math.inf
    assert _cdf_inverse(0.25, spec) == pytest.approx(0.9127551249019591)
    assert _cdf_inverse(0.5, spec) == 1.25
    assert _cdf_inverse(0.75, spec) == pytest.approx(1.587244875098041)
    assert _cdf_inverse(1.0, spec) == math.inf


def test_finite_grid_with_zero_variance():
    space = {
        'category': {'_type': 'choice', '_value': ['a', 'b']},
        'step': {'_type': 'quniform', '_value': [0, 1, 0.6]},
        'constant': {'_type': 'normal', '_value': [1, 0]},
        'quantized': {'_type': 'qlognormal', '_value': [math.log(5.2), 0, 2]},
    }
    tuner = GridSearchTuner()
    tuner.update_search_space(space)

    seen = set()
    for trial_id in range(6):
        params = tuner.generate_parameters(trial_id)
        assert params['constant'] == 1.0
        assert params['quantized'] == 6.0
        seen.add((params['category'], params['step']))

    assert seen == {(category, step) for category in ('a', 'b') for step in (0.0, 0.6, 1.0)}
    with pytest.raises(nni.NoMoreTrialError):
        tuner.generate_parameters(6)
