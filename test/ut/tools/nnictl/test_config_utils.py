# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

import json
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest import TestCase, main

import pytest

from nni.tools.nnictl import config_utils, registry_publication as publication
from nni.tools.nnictl.config_utils import Config, Experiments
from nni.tools.nnictl.registry_json import RegistryDataError
from nni.tools.nnictl.registry_lock import RegistryLock, RegistryLockOwnershipError
from nni.tools.nnictl.registry_publication import RegistryPublicationError

HOME_PATH = str(Path(__file__).parent / 'mock/nnictl_metadata')
OLD = b'{"old":{"status":"STOPPED","unknown":[null,true,"\\u96ea"]},"legacy":["N/A",42]}'


class CommonUtilsTestCase(TestCase):
    def test_update_experiment(self):
        with TemporaryDirectory() as home:
            experiment = Experiments(home)
            experiment.add_experiment('xOpEwA5w', 8081, 'N/A', 'local', 'test', endTime='N/A', status='INITIALIZED')
            self.assertTrue('xOpEwA5w' in experiment.get_all_experiments())
            experiment.remove_experiment('xOpEwA5w')
            self.assertFalse('xOpEwA5w' in experiment.get_all_experiments())

    def test_get_config(self):
        config = Config('xOpEwA5w', HOME_PATH)
        self.addCleanup(config.conn.close)
        self.assertEqual(config.get_config()['experimentName'], 'test_config')


@pytest.fixture
def registry(tmp_path):
    file = tmp_path / '[literal] {braces} space' / '.experiment'
    file.parent.mkdir()
    file.write_bytes(OLD)
    file.chmod(0o640)
    return file


def add(experiments, name='new', **kwargs):
    return experiments.add_experiment(name, 'N/A', 'N/A', 'N/A', 'NAS', **kwargs)


def disk(file):
    return json.loads(file.read_bytes())


def test_cold_and_nas(tmp_path):
    home = tmp_path / 'new-home'
    file = home / '.experiment'
    obj = Experiments(home)
    assert obj.get_all_experiments() == {} and not file.exists()
    assert isinstance(obj.lock, RegistryLock)
    assert obj.update_experiment('absent', 'status', 'DONE') is False
    assert not file.exists()
    assert add(obj) is None
    assert disk(file) == obj.get_all_experiments() == {'new': {
        'id': 'new', 'port': 'N/A', 'startTime': 'N/A', 'endTime': 'N/A', 'status': 'INITIALIZED',
        'platform': 'N/A', 'experimentName': 'NAS', 'tag': [], 'pid': None, 'webuiUrl': [],
        'logDir': '', 'prefixUrl': None}}
    assert file.stat().st_mode & 0o777 == 0o600
    assert (home / '.experiment.sqlite-lock').stat().st_size == 0


def test_missing_remove_initializes_empty(tmp_path):
    obj = Experiments(tmp_path)
    assert obj.remove_experiment('absent') is None
    assert disk(tmp_path / '.experiment') == obj.get_all_experiments() == {}


def test_crud_preserves_fields_and_snapshot(registry):
    obj = Experiments(registry.parent)
    other = Experiments(registry.parent)
    assert add(other, 'external', tag=['x']) is None
    assert 'external' not in obj.get_all_experiments()
    before = registry.stat()
    assert obj.update_experiment('old', 'status', 'DONE') is True
    assert registry.stat().st_ino != before.st_ino
    assert registry.stat().st_mode & 0o777 == 0o640
    assert (registry.stat().st_uid, registry.stat().st_gid) == (before.st_uid, before.st_gid)
    assert obj.update_experiment('old', 'status', None) is True
    assert obj.update_experiment('old', 'nonexistent', None) is True
    assert obj.get_all_experiments() == disk(registry)
    assert disk(registry)['old'] == {'unknown': [None, True, '\u96ea']}
    assert disk(registry)['external']['tag'] == ['x']
    assert disk(registry)['legacy'] == ['N/A', 42]
    assert obj.remove_experiment('legacy') is None
    assert 'legacy' not in disk(registry)
    assert 'legacy' in other.get_all_experiments()


def test_missing_update_does_not_publish(registry):
    obj = Experiments(registry.parent)
    before = registry.stat()
    assert obj.update_experiment('missing', 'status', 'DONE') is False
    assert registry.read_bytes() == OLD and registry.stat().st_ino == before.st_ino


@pytest.mark.parametrize('raw', [b'', b'{', b'[]', b'null', b'{"a":1,"a":2}',
                                b'{"x":{"__nni_obj__":0}}', b'{"x":"\xff"}'])
def test_invalid_constructor_and_mutation(registry, raw):
    obj = Experiments(registry.parent)
    cached = obj.get_all_experiments()
    registry.write_bytes(raw)
    with pytest.raises(RegistryDataError):
        Experiments(registry.parent)
    for mutate in (lambda: add(obj), lambda: obj.update_experiment('old', 'status', 'DONE'),
                   lambda: obj.remove_experiment('old')):
        with pytest.raises(RegistryDataError):
            mutate()
        assert registry.read_bytes() == raw and obj.get_all_experiments() is cached


@pytest.mark.parametrize('record', [[], None, 42, 'legacy', True])
def test_unsupported_record_update_and_explicit_remove(registry, record):
    registry.write_text(json.dumps({'target': record, 'other': {'unknown': 7}}))
    obj = Experiments(registry.parent)
    original = registry.read_bytes()
    for value in (None, 'DONE'):
        with pytest.raises(RegistryDataError):
            obj.update_experiment('target', 'status', value)
        assert registry.read_bytes() == original
    obj.remove_experiment('target')
    assert disk(registry) == {'other': {'unknown': 7}}


@pytest.mark.parametrize('mutation', ['add', 'update', 'remove'])
@pytest.mark.parametrize('phase', ['before', 'after'])
def test_publication_cache_and_no_replay(registry, monkeypatch, mutation, phase):
    obj = Experiments(registry.parent)
    other = Experiments(registry.parent)
    add(other, 'external')
    fresh = disk(registry)
    raw = registry.read_bytes()
    calls = []
    real_replace = publication.os.replace
    real_fsync = publication.os.fsync
    marker = OSError('injected publication failure')
    def replace(*args, **kwargs):
        calls.append('replace')
        if phase == 'before':
            raise marker
        return real_replace(*args, **kwargs)
    def fsync(fd):
        import stat
        if phase == 'after' and stat.S_ISDIR(publication.os.fstat(fd).st_mode):
            raise marker
        return real_fsync(fd)
    monkeypatch.setattr(publication.os, 'replace', replace)
    monkeypatch.setattr(publication.os, 'fsync', fsync)
    with pytest.raises(RegistryPublicationError) as caught:
        if mutation == 'add':
            add(obj)
        elif mutation == 'update':
            obj.update_experiment('old', 'status', 'DONE')
        else:
            obj.remove_experiment('old')
    assert caught.value.published is (phase == 'after')
    assert caught.value.__cause__ is marker
    assert calls == ['replace']
    if phase == 'before':
        assert registry.read_bytes() == raw and obj.get_all_experiments() == fresh
    else:
        expected = fresh
        if mutation == 'add':
            assert disk(registry)['new']['experimentName'] == 'NAS'
            expected['new'] = disk(registry)['new']
        elif mutation == 'update':
            expected['old']['status'] = 'DONE'
        else:
            del expected['old']
        assert obj.get_all_experiments() == disk(registry) == expected


def test_invalid_mutation_does_not_change_cache(registry):
    obj = Experiments(registry.parent)
    with pytest.raises(RegistryPublicationError) as error:
        obj.update_experiment('old', 'bad', float('nan'))
    assert error.value.published is False
    assert isinstance(error.value.__cause__, RegistryDataError)
    assert registry.read_bytes() == OLD
    assert obj.get_all_experiments() == json.loads(OLD)


def test_release_error_after_success(registry, monkeypatch):
    import sqlite3
    obj = Experiments(registry.parent)
    real_connect = sqlite3.connect
    marker = OSError('injected rollback error')
    calls = []
    class Connection:
        def __init__(self, real): self.real = real
        def execute(self, sql, *args, **kwargs):
            if sql == 'ROLLBACK':
                calls.append(sql)
                raise marker
            return self.real.execute(sql, *args, **kwargs)
        def close(self):
            calls.append('close')
            return self.real.close()
    monkeypatch.setattr(sqlite3, 'connect', lambda *a, **k: Connection(real_connect(*a, **k)))
    with pytest.raises(BaseExceptionGroup) as error:
        obj.update_experiment('old', 'status', 'DONE')
    assert error.value.exceptions == (marker,)
    assert calls == ['ROLLBACK', 'close']
    assert obj.get_all_experiments() == disk(registry)
    assert disk(registry)['old']['status'] == 'DONE'


def test_raw_unlocked_and_success(registry):
    obj = Experiments(registry.parent)
    with pytest.raises(RegistryLockOwnershipError): obj.read_file()
    with pytest.raises(RegistryLockOwnershipError): obj.write_file()
    assert registry.read_bytes() == OLD
    with obj.lock:
        obj.experiments = obj.read_file()
        obj.experiments['old']['status'] = 'RAW'
        assert obj.write_file() is None
        with pytest.raises(RegistryDataError): obj.write_file()
    assert disk(registry)['old']['status'] == 'RAW'
    assert obj.get_all_experiments() == disk(registry)


def test_raw_stale_same_mtime(registry):
    import os
    obj = Experiments(registry.parent)
    obj.experiments['old']['status'] = 'STALE'
    st = registry.stat()
    other = Experiments(registry.parent)
    other.update_experiment('old', 'status', 'FRESH')
    os.utime(registry, ns=(st.st_atime_ns, st.st_mtime_ns))
    raw = registry.read_bytes()
    assert registry.stat().st_mtime_ns == st.st_mtime_ns
    with obj.lock, pytest.raises(RegistryDataError, match='snapshot changed'):
        obj.write_file()
    assert registry.read_bytes() == raw
    assert obj.get_all_experiments() == disk(registry)


def test_raw_snapshot_not_bound_to_unrelated_mapping(registry):
    obj = Experiments(registry.parent)
    with obj.lock:
        obj.read_file()  # deliberately discard fresh mapping
        with pytest.raises(RegistryDataError, match='current read_file snapshot'):
            obj.write_file()
    assert registry.read_bytes() == OLD


def test_raw_failure_restores_fresh_cache(registry):
    obj = Experiments(registry.parent)
    with obj.lock:
        obj.experiments = obj.read_file()
        obj.experiments['old']['bad'] = float('inf')
        with pytest.raises(RegistryPublicationError) as error:
            obj.write_file()
    assert error.value.published is False
    assert registry.read_bytes() == OLD and obj.get_all_experiments() == json.loads(OLD)


def test_nested_existing_lock(registry):
    obj = Experiments(registry.parent)
    with obj.lock:
        assert obj.update_experiment('old', 'status', 'DONE') is True
        assert obj.lock.held_path == str(registry.resolve())
        assert disk(registry)['old']['status'] == 'DONE'
    with pytest.raises(RegistryLockOwnershipError):
        _ = obj.lock.held_path


def test_raw_invalid_revalidation_restores_last_read(registry):
    obj = Experiments(registry.parent)
    with obj.lock:
        obj.experiments = obj.read_file()
        obj.experiments['old']['status'] = 'STAGED'
        registry.write_bytes(b'{')
        with pytest.raises(RegistryDataError):
            obj.write_file()
    assert registry.read_bytes() == b'{'
    assert obj.get_all_experiments() == json.loads(OLD)


@pytest.mark.parametrize('published', [False, True])
def test_uncertain_publication_observes_without_replay(registry, monkeypatch, published):
    obj = Experiments(registry.parent)
    calls = []
    actual = config_utils.publish_registry
    marker = RegistryPublicationError('replace', None, False)
    def uncertain(lock, staged):
        calls.append(staged)
        if published:
            actual(lock, staged)
        raise marker
    monkeypatch.setattr(config_utils, 'publish_registry', uncertain)
    with pytest.raises(RegistryPublicationError) as error:
        obj.update_experiment('old', 'status', 'DONE')
    assert error.value is marker and len(calls) == 1
    assert obj.get_all_experiments() == disk(registry)
    assert disk(registry)['old']['status'] == ('DONE' if published else 'STOPPED')


def test_uncertain_readback_failure_preserves_both_errors(registry, monkeypatch):
    obj = Experiments(registry.parent)
    primary = RegistryPublicationError('replace', None, False)
    observation = OSError('injected readback failure')
    read = config_utils.read_registry
    calls = []
    def fail_publish(lock, staged):
        calls.append('publish')
        raise primary
    def fail_read(lock):
        calls.append('read')
        if len(calls) > 1:
            raise observation
        return read(lock)
    monkeypatch.setattr(config_utils, 'publish_registry', fail_publish)
    monkeypatch.setattr(config_utils, 'read_registry', fail_read)
    with pytest.raises(BaseExceptionGroup) as error:
        obj.update_experiment('old', 'status', 'DONE')
    assert error.value.exceptions == (primary, observation)
    assert error.value.__cause__ is primary
    assert calls == ['read', 'publish', 'read']
    assert obj.get_all_experiments() == json.loads(OLD)
    assert registry.read_bytes() == OLD


if __name__ == '__main__':
    main()
