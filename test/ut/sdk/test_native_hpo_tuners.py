# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

"""Core tuner behavior without optional ML frameworks or a running manager."""

import math
from unittest.mock import Mock

import pytest

import nni
from nni.algorithms.hpo.batch_tuner import BatchTuner
from nni.algorithms.hpo.gridsearch_tuner import GridSearchTuner
from nni.algorithms.hpo.random_tuner import RandomTuner
from nni.algorithms.hpo import tpe_tuner
from nni.algorithms.hpo.tpe_tuner import TpeTuner


pytestmark = pytest.mark.filterwarnings('error::RuntimeWarning')


def test_random_seed_and_domains():
    space = {
        'x': {'_type': 'uniform', '_value': [-2, 3]},
        'rate': {'_type': 'loguniform', '_value': [0.001, 0.1]},
        'step': {'_type': 'quniform', '_value': [0, 1, 0.25]},
        'model': {'_type': 'choice', '_value': [
            {'_name': 'a', 'depth': {'_type': 'randint', '_value': [1, 4]}},
            {'_name': 'b', 'width': {'_type': 'choice', '_value': [8, 16]}},
        ]},
    }

    def run():
        tuner = RandomTuner(seed=123)
        tuner.update_search_space(space)
        result = []
        for i in range(20):
            params = tuner.generate_parameters(i)
            assert -2 <= params['x'] <= 3
            assert 0.001 <= params['rate'] <= 0.1
            assert params['step'] in [0, 0.25, 0.5, 0.75, 1]
            model = params['model']
            if model['_name'] == 'a':
                assert set(model) == {'_name', 'depth'}
                assert model['depth'] in [1, 2, 3]
            else:
                assert model['_name'] == 'b'
                assert set(model) == {'_name', 'width'}
                assert model['width'] in [8, 16]
            assert nni.load(nni.dump(params)) == params
            tuner.receive_trial_result(i, params, float(i))
            tuner.trial_end(i, True)
            result.append(params)
        return result

    first = run()
    assert first == run()
    assert len({nni.dump(p, sort_keys=True) for p in first}) == 20


@pytest.mark.parametrize('factory', [lambda: RandomTuner(seed=123), GridSearchTuner],
                         ids=['random', 'grid'])
def test_finite_nested_search_space(factory):
    space = {
        'step': {'_type': 'quniform', '_value': [0, 1, 0.5]},
        'model': {'_type': 'choice', '_value': [
            {'_name': 'a', 'depth': {'_type': 'randint', '_value': [1, 3]}},
            {'_name': 'b', 'width': {'_type': 'choice', '_value': [8, 16]}},
        ]},
    }
    tuner = factory()
    tuner.update_search_space(space)
    seen = set()
    for i in range(12):
        params = tuner.generate_parameters(i)
        model = params['model']
        if model['_name'] == 'a':
            assert set(model) == {'_name', 'depth'}
            key = ('a', model['depth'], params['step'])
        else:
            assert model['_name'] == 'b'
            assert set(model) == {'_name', 'width'}
            key = ('b', model['width'], params['step'])
        assert key not in seen
        seen.add(key)
    expected = {(name, value, step)
                for name, values in [('a', [1, 2]), ('b', [8, 16])]
                for value in values for step in (0, 0.5, 1)}
    assert seen == expected
    with pytest.raises(nni.NoMoreTrialError):
        tuner.generate_parameters(12)


def test_grid_continuous_subdivision():
    tuner = GridSearchTuner()
    tuner.update_search_space({'x': {'_type': 'uniform', '_value': [0, 1]}})
    samples = [tuner.generate_parameters(i)['x'] for i in range(7)]
    assert samples == [0.5, 0.25, 0.75, 0.125, 0.375, 0.625, 0.875]


def _batch_space():
    return {'combine_params': {'_type': 'choice', '_value': [
        {'x': 1, 'y': 'a'}, {'x': 2, 'y': 'b'}, {'x': 3, 'y': 'a'},
    ]}}


def test_batch_order_and_exhaustion():
    tuner = BatchTuner()
    tuner.update_search_space(_batch_space())
    assert tuner.generate_multiple_parameters([0, 1, 2, 3]) == [
        {'x': 1, 'y': 'a'}, {'x': 2, 'y': 'b'}, {'x': 3, 'y': 'a'},
    ]
    with pytest.raises(nni.NoMoreTrialError):
        tuner.generate_parameters(4)


def test_batch_import_completed_trial():
    tuner = BatchTuner()
    tuner.update_search_space(_batch_space())
    tuner.import_data([{'parameter': {'x': 2, 'y': 'b'}, 'value': 1.0}])
    assert tuner.generate_multiple_parameters([0, 1, 2]) == [
        {'x': 1, 'y': 'a'}, {'x': 3, 'y': 'a'},
    ]


@pytest.mark.parametrize('mode', ['minimize', 'maximize'])
def test_tpe_feedback_after_warmup(mode, monkeypatch):
    # Wrap the real model functions: verify they run, without replacing their
    # numerical behavior or assuming a stochastic optimizer reaches an optimum.
    normal = Mock(wraps=tpe_tuner.suggest_normal)
    categorical = Mock(wraps=tpe_tuner.suggest_categorical)
    monkeypatch.setattr(tpe_tuner, 'suggest_normal', normal)
    monkeypatch.setattr(tpe_tuner, 'suggest_categorical', categorical)
    space = {
        'x': {'_type': 'uniform', '_value': [-5, 5]},
        'category': {'_type': 'choice', '_value': ['a', 'b', 'c']},
    }

    def run():
        normal.reset_mock()
        categorical.reset_mock()
        tuner = TpeTuner(optimize_mode=mode, seed=123, tpe_args={
            'n_startup_jobs': 4, 'constant_liar_type': None,
        })
        tuner.update_search_space(space)
        result = []
        for i in range(32):
            params = tuner.generate_parameters(i)
            if i < 4:
                assert normal.call_count == categorical.call_count == 0
            else:
                assert normal.call_count == categorical.call_count == i - 3
            assert math.isfinite(params['x']) and -5 <= params['x'] <= 5
            assert params['category'] in ['a', 'b', 'c']
            loss = (params['x'] - 1.5) ** 2 + (params['category'] != 'b')
            reward = loss if mode == 'minimize' else -loss
            metric = reward if i % 2 == 0 else {'default': reward, 'aux': 1.0}
            tuner.receive_trial_result(i, params, metric)
            tuner.trial_end(i, True)
            assert tuner._history[('x',)][-1].loss == pytest.approx(loss)
            assert len(tuner._history[('x',)]) == i + 1
            assert not tuner._running_params
            assert nni.load(nni.dump(params)) == params
            result.append(params)
        return result

    first = run()
    assert first == run()


def test_tpe_conditional_import_and_feedback(monkeypatch):
    space = {'model': {'_type': 'choice', '_value': [
        {'_name': 'a', 'x': {'_type': 'uniform', '_value': [0, 1]}},
        {'_name': 'b', 'width': {'_type': 'choice', '_value': [8, 16]}},
    ]}}
    tuner = TpeTuner(seed=123, tpe_args={
        'n_startup_jobs': 4, 'constant_liar_type': None,
    })
    tuner.update_search_space(space)
    tuner.import_data([
        {'parameter': {'model': {'_name': 'a', 'x': x}}, 'value': x}
        for x in (0.1, 0.2, 0.3, 0.4)
    ] + [{'parameter': {'model': {'_name': 'b', 'width': 8}},
          'value': {'default': 0.5}}])

    key_a = ('model', 0, 'x')
    key_b = ('model', 1, 'width')
    assert len(tuner._history[key_a]) == 4
    assert len(tuner._history[key_b]) == 1

    # A conditional parameter with insufficient history is still warming up,
    # even when the root and another branch have reached the model phase.
    warmup = Mock(wraps=tpe_tuner.random_tuner.suggest_parameter)
    monkeypatch.setattr(tpe_tuner.random_tuner, 'suggest_parameter', warmup)
    index = tpe_tuner.suggest_parameter(
        tuner.args, tuner.rng, tuner.space[key_b], tuner._history[key_b]
    )
    assert index in [0, 1]
    warmup.assert_called_once()

    for i in range(12):
        before = {key: len(tuner._history[key]) for key in (key_a, key_b)}
        params = tuner.generate_parameters(i)
        model = params['model']
        if model['_name'] == 'a':
            assert set(model) == {'_name', 'x'}
            assert 0 <= model['x'] <= 1
            active, inactive = key_a, key_b
            loss = model['x']
        else:
            assert model['_name'] == 'b'
            assert set(model) == {'_name', 'width'}
            assert model['width'] in [8, 16]
            active, inactive = key_b, key_a
            loss = model['width'] / 16.0
        tuner.receive_trial_result(i, params, loss)
        tuner.trial_end(i, True)
        assert len(tuner._history[active]) == before[active] + 1
        assert len(tuner._history[inactive]) == before[inactive]
        assert len(tuner._history[('model',)]) == 6 + i


@pytest.mark.parametrize('liar', ['best', 'worst', 'mean'])
def test_tpe_concurrent_feedback_and_failed_trial(liar):
    tuner = TpeTuner(seed=123, tpe_args={
        'n_startup_jobs': 4, 'constant_liar_type': liar,
    })
    tuner.update_search_space({'x': {'_type': 'uniform', '_value': [-2, 2]}})
    for i in range(4):
        params = tuner.generate_parameters(i)
        tuner.receive_trial_result(i, params, params['x'] ** 2)
        tuner.trial_end(i, True)

    pending = tuner.generate_multiple_parameters([4, 5])
    assert len(pending) == 2
    assert all(-2 <= p['x'] <= 2 for p in pending)
    assert set(tuner._running_params) == {4, 5}
    assert len(tuner._history[('x',)]) == 4
    tuner.trial_end(4, False)
    assert set(tuner._running_params) == {5}
    tuner.receive_trial_result(5, pending[1], pending[1]['x'] ** 2)
    tuner.trial_end(5, True)
    assert not tuner._running_params
    assert len(tuner._history[('x',)]) == 5
