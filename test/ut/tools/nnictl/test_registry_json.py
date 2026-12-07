# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

import json
from pathlib import Path

import nni
import pytest

from nni.tools.nnictl.registry_json import RegistryDataError, parse_registry, serialize_registry


CASES = json.loads(Path(__file__).with_name('registry_json_cases.json').read_text(encoding='utf-8'))


def raw(case):
    return bytes.fromhex(case['hex']) if 'hex' in case else case['text'].encode('utf-8')


@pytest.mark.parametrize('case', CASES['valid'], ids=lambda case: case['id'])
def test_valid_registry(case, monkeypatch):
    original_load = nni.load
    calls = []

    def load(*args, **kwargs):
        calls.append(kwargs)
        return original_load(*args, **kwargs)

    monkeypatch.setattr(nni, 'load', load)
    expected = json.loads(raw(case).decode('utf-8'))
    parsed = parse_registry(raw(case))
    assert parsed == expected
    assert calls == [{'ignore_comments': False, 'allow_duplicates': False}]
    output = serialize_registry(parsed)
    assert output == nni.dump(expected, indent=4, allow_nan=False).encode('utf-8')
    assert parse_registry(output) == expected
    assert len(calls) == 2


@pytest.mark.parametrize('case', CASES['invalid'], ids=lambda case: case['id'])
def test_invalid_registry_never_decodes(case, monkeypatch):
    def forbidden(*_args, **_kwargs):
        pytest.fail('unsafe registry reached NNI decoder')

    monkeypatch.setattr(nni, 'load', forbidden)
    with pytest.raises(RegistryDataError):
        parse_registry(raw(case))


class CustomValue:
    def _dump(self):
        pytest.fail('unsupported object reached serializer hook')


@pytest.mark.parametrize('value', [
    [], None, {'x': float('nan')}, {'x': float('inf')}, {'x': -0.0},
    {'x': 9007199254740992}, {'x': 9007199254740992.0}, {'x': '\ud800'},
    {1: 'non-string key'}, {'x': {'__symbol__': None}}, {'x': (1, 2)},
    {'x': CustomValue()}, {'x': b'bytes'}, {'x': {1, 2}},
], ids=['root_array', 'root_null', 'nan', 'infinity', 'negative_zero', 'unsafe_int', 'unsafe_float',
        'surrogate', 'nonstring_key', 'marker', 'tuple', 'custom', 'bytes', 'set'])
def test_invalid_memory_never_encodes(value, monkeypatch):
    def forbidden(*_args, **_kwargs):
        pytest.fail('invalid in-memory data reached NNI encoder')

    monkeypatch.setattr(nni, 'dump', forbidden)
    with pytest.raises(RegistryDataError):
        serialize_registry(value)


def test_cycle_and_shared_value(monkeypatch):
    shared = {'data': [1, True]}
    assert parse_registry(serialize_registry({'a': shared, 'b': shared})) == {'a': shared, 'b': shared}
    shared['cycle'] = shared
    monkeypatch.setattr(nni, 'dump', lambda *_args, **_kwargs: pytest.fail('cycle reached encoder'))
    with pytest.raises(RegistryDataError, match='Cyclic'):
        serialize_registry(shared)


@pytest.mark.parametrize('output', ['{"e":NaN}', '{"e":2}', '{"e":true}'], ids=['nonfinite', 'changed_number', 'changed_type'])
def test_encoder_output_rechecked(output, monkeypatch):
    monkeypatch.setattr(nni, 'dump', lambda *_args, **_kwargs: output)
    with pytest.raises(RegistryDataError):
        serialize_registry({'e': 1})


def test_decoder_output_rechecked(monkeypatch):
    monkeypatch.setattr(nni, 'load', lambda *_args, **_kwargs: {'e': True})
    with pytest.raises(RegistryDataError, match='decoder changed'):
        parse_registry(b'{"e":1}')
