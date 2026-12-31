# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.
"""Dependency-light numerical and budget checks; no optimizer quality claim."""
import math
import random
from unittest.mock import patch

import numpy as np
import pytest

from nni.algorithms.hpo.gp_tuner.gp_tuner import GPTuner
from nni.algorithms.hpo.gp_tuner import util
from nni.algorithms.hpo.metis_tuner import lib_acquisition_function as metis
from nni.algorithms.hpo.evolution_tuner import EvolutionTuner
from nni.algorithms.hpo.regularized_evolution_tuner import RegularizedEvolutionTuner
from nni.algorithms.hpo.medianstop_assessor import MedianstopAssessor
from nni.algorithms.hpo.hyperband_advisor import Bracket
from nni.assessor import AssessResult


@pytest.mark.parametrize("mode", ["minimize", "maximize"])
@pytest.mark.parametrize("utility", ["ei", "ucb", "poi"])
def test_gp_real_post_warmup(mode, utility):
    tuner = GPTuner(optimize_mode=mode, utility=utility, cold_start_num=3,
                    selection_num_warm_up=24, selection_num_starting_points=3)
    tuner._random_state.seed(123)
    # Keep the actual sklearn fit and SciPy optimization, bound test cost.
    tuner._gp.n_restarts_optimizer = 0
    tuner.update_search_space({
        "x": {"_type": "uniform", "_value": [-2, 2]},
        "category": {"_type": "choice", "_value": [1, 3, 5]},
        "integer": {"_type": "randint", "_value": [0, 3]},
    })
    with patch.object(util, "minimize", wraps=util.minimize) as minimize:
        for i in range(5):
            p = tuner.generate_parameters(i)
            assert math.isfinite(p["x"]) and -2 <= p["x"] <= 2
            assert p["category"] in [1, 3, 5]
            assert p["integer"] in [0, 1, 2]
            value = (p["x"] - 0.5)**2 + p["category"] + p["integer"]
            tuner.receive_trial_result(i, p, {"default": value})
            expected = -value if mode == "minimize" else value
            assert tuner._space.target[-1] == expected
        assert minimize.call_count == 6
        assert all(np.asarray(c.args[1]).ndim == 1 for c in minimize.call_args_list)


@pytest.mark.parametrize("acquisition,tag", [
    (metis.next_hyperparameter_expected_improvement, "ei"),
    (metis.next_hyperparameter_lowest_confidence, "lc"),
    (metis.next_hyperparameter_lowest_mu, "lm"),
])
@pytest.mark.parametrize("constrained", [False, True])
def test_metis_actual_scipy_acquisition(acquisition, tag, constrained):
    def predict(x):
        return 2.0 + (x[0] - 0.5)**2 + (x[1] - 2)**2, 0.5 + 0.1*x[0]**2

    bounds = [[0.0, 1.0], [2, 4, 6]]
    types = ["range_continuous", "discrete_int"]
    seeds = [[0.2, 2], [0.8, 4], [0.6, 6]]
    args = [predict, (), bounds, types]
    if tag == "ei":
        args.append([3.0, 4.0, 5.0])
    args.append(seeds)
    constraint = (lambda x: x[1] != 6) if constrained else None
    with patch.object(metis, "minimize", wraps=metis.minimize) as minimize:
        result = acquisition(*args, minimize_constraints_fun=constraint)
        assert minimize.call_count == len(seeds)
        assert all(np.asarray(c.kwargs["x0"]).ndim == 1 for c in minimize.call_args_list)
    assert result["acquisition_func"] == tag
    x = result["hyperparameter"]
    assert 0 <= x[0] <= 1 and x[1] in [2, 4, 6]
    if constrained:
        assert x[1] != 6
    assert (result["expected_mu"], result["expected_sigma"]) == predict(x)


@pytest.mark.parametrize("mode", ["maximize", "minimize"])
def test_evolution_after_initial_population(mode):
    tuner = EvolutionTuner(optimize_mode=mode, population_size=3)
    tuner.update_search_space({"x": {"_type": "choice", "_value": [1, 2, 3, 4]},
                               "y": {"_type": "choice", "_value": [10, 20]}})
    tuner.random_state.seed(123)
    for i in range(7):
        p, = tuner.generate_multiple_parameters([i])
        assert p["x"] in [1, 2, 3, 4] and p["y"] in [10, 20]
        tuner.receive_trial_result(i, p, {"default": float(i)})
        tuner.trial_end(i, True)
        assert tuner.num_running_trials == 0 and not tuner.running_trials
    assert len(tuner.population) == 3
    assert all(ind.result is not None for ind in tuner.population)
    p, = tuner.generate_multiple_parameters([7])
    tuner.trial_end(7, False)
    assert not tuner.running_trials and len(tuner.population) == 3


@pytest.mark.parametrize("mode", ["maximize", "minimize"])
def test_regularized_evolution_supported_architecture_space(mode):
    # This algorithm is NAS-specific, not a generic HPO choice-space tuner.
    tuner = RegularizedEvolutionTuner(optimize_mode=mode, population_size=3, sample_size=2)
    tuner.update_search_space({"layer": {"_type": "layer_choice", "_value": ["a", "b"]},
                               "input": {"_type": "input_choice", "_value":
                                         {"candidates": ["x", "y"], "n_chosen": 1}}})
    for i in range(6):
        p = tuner.generate_parameters(i)
        assert p["layer"]["_value"] in ["a", "b"]
        assert p["input"]["_value"] in [["x"], ["y"]]
        tuner.receive_trial_result(i, p, float(i))
        tuner.trial_end(i, True)
        assert len(tuner.population) <= 3
    assert len(tuner.population) == 3
    assert [x.parameter_id for x in tuner.population] == [3, 4, 5]


@pytest.mark.parametrize("mode,good,bad", [("maximize", 5, 1), ("minimize", 1, 5)])
def test_medianstop_completed_baseline(mode, good, bad):
    assessor = MedianstopAssessor(optimize_mode=mode, start_step=2)
    assert assessor.assess_trial("baseline", [3]) is AssessResult.Good
    assert assessor.assess_trial("baseline", [3, 3]) is AssessResult.Good
    assessor.trial_end("baseline", True)
    assert assessor.assess_trial("good", [good, good]) is AssessResult.Good
    assert assessor.assess_trial("bad", [bad, bad]) is AssessResult.Bad
    assessor.trial_end("bad", False)
    assert "bad" not in assessor._running_history
    assert "bad" not in assessor._completed_avg_history


@pytest.mark.parametrize("mode", ["maximize", "minimize"])
def test_hyperband_actual_bracket_promotion(mode):
    bracket = Bracket("fixture", 1, 1, 3, 9, mode)
    assert bracket.get_n_r() == (3, 3)
    configs = bracket.get_hyperparameter_configurations(
        3, 3, {"x": {"_type": "choice", "_value": [1, 2, 3]}}, np.random.RandomState(123))
    assert len(configs) == 3
    for i, (key, p) in enumerate(configs):
        assert p["TRIAL_BUDGET"] == 3 and p["x"] in [1, 2, 3]
        bracket.set_config_perf(0, key, 2, i)
        bracket.set_config_perf(0, key, 1, 999)  # stale intermediate result
    expected_key = configs[2 if mode == "maximize" else 0][0]
    assert bracket.inform_trial_end(0) is None
    assert bracket.inform_trial_end(0) is None
    promoted, = bracket.inform_trial_end(0)
    key, p = promoted
    assert key.split("_")[-1] == expected_key.split("_")[-1]
    assert p["TRIAL_BUDGET"] == 9
    assert bracket.is_completed()
