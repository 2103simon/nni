# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

import os
import sqlite3
import threading
from concurrent.futures import ThreadPoolExecutor

import pytest

from nni.tools.nnictl.registry_lock import (
    RegistryLock, RegistryLockBusyError, RegistryLockOwnershipError, registry_lock_path
)


def test_persistent_sidecar(tmp_path):
    root = tmp_path / '[literal] {braces} space'
    root.mkdir()
    file = root / '.experiment'
    file.write_bytes(b'{"existing":{}}')
    lock = RegistryLock(file)
    with lock:
        assert lock.held_path == os.path.realpath(file)
        before = os.stat(registry_lock_path(file))
    with lock:
        after = os.stat(registry_lock_path(file))
    assert (before.st_dev, before.st_ino) == (after.st_dev, after.st_ino)
    assert file.read_bytes() == b'{"existing":{}}'
    assert sorted(p.name for p in root.iterdir()) == ['.experiment', '.experiment.sqlite-lock']


def test_missing_registry(tmp_path):
    file = tmp_path / '.experiment'
    with RegistryLock(file):
        assert not file.exists()
        assert os.path.isfile(registry_lock_path(file))
    assert not file.exists()


def test_parent_alias(tmp_path):
    real = tmp_path / 'real'
    (real / 'child').mkdir(parents=True)
    (tmp_path / 'alias').symlink_to(real / 'child', target_is_directory=True)
    alias = tmp_path / 'alias' / '..' / '.experiment'
    file = real / '.experiment'
    assert registry_lock_path(alias) == registry_lock_path(file)
    with RegistryLock(alias):
        with pytest.raises(RegistryLockOwnershipError, match='Recursive'):
            with RegistryLock(file):
                pytest.fail('recursive acquisition')
    with RegistryLock(file):
        pass


@pytest.mark.parametrize('kind', ['symlink', 'hardlink', 'directory'])
@pytest.mark.parametrize('target', ['registry', 'sidecar'])
def test_unsupported_identity(tmp_path, kind, target):
    file = tmp_path / '.experiment'
    candidate = file if target == 'registry' else tmp_path / '.experiment.sqlite-lock'
    original = tmp_path / 'original'
    original.write_bytes(b'untouched')
    if kind == 'symlink':
        candidate.symlink_to(original)
    elif kind == 'hardlink':
        os.link(original, candidate)
    else:
        candidate.mkdir()
    with pytest.raises(ValueError, match='Unsupported'):
        with RegistryLock(file):
            pytest.fail('unsupported identity acquired')
    assert original.read_bytes() == b'untouched'


def test_permanent_errors(tmp_path):
    with pytest.raises(FileNotFoundError):
        with RegistryLock(tmp_path / 'missing' / '.experiment'):
            pytest.fail('missing parent acquired')
    file = tmp_path / '.experiment'
    sidecar = tmp_path / '.experiment.sqlite-lock'
    sidecar.write_bytes(b'not a database')
    with pytest.raises(sqlite3.DatabaseError) as caught:
        with RegistryLock(file):
            pytest.fail('invalid sidecar acquired')
    assert caught.value.sqlite_errorcode == sqlite3.SQLITE_NOTADB
    assert sidecar.read_bytes() == b'not a database'


def test_immediate_contention(tmp_path):
    file = tmp_path / '.experiment'
    db = sqlite3.connect(registry_lock_path(file), timeout=0, isolation_level=None)
    try:
        db.execute('BEGIN IMMEDIATE')
        with pytest.raises(RegistryLockBusyError) as caught:
            with RegistryLock(file, blocking=False):
                pytest.fail('blocked acquisition entered')
        assert caught.value.__cause__.sqlite_errorcode == sqlite3.SQLITE_BUSY
    finally:
        db.close()
    with RegistryLock(file, blocking=False):
        pass


def test_nested_ownership(tmp_path):
    lock = RegistryLock(tmp_path / '.experiment')
    with pytest.raises(RegistryLockOwnershipError):
        _ = lock.held_path
    with lock:
        with lock:
            assert lock.held_path.endswith('.experiment')
        db = sqlite3.connect(registry_lock_path(lock.held_path), timeout=0, isolation_level=None)
        try:
            with pytest.raises(sqlite3.OperationalError) as caught:
                db.execute('BEGIN IMMEDIATE')
            assert caught.value.sqlite_errorcode == sqlite3.SQLITE_BUSY
        finally:
            db.close()
    with lock:
        pass


@pytest.mark.parametrize('same_instance', [True, False])
def test_thread_contention(tmp_path, same_instance):
    file = tmp_path / '.experiment'
    holder = RegistryLock(file)
    contender = holder if same_instance else RegistryLock(file)
    attempting = threading.Event()
    entered = threading.Event()

    def acquire():
        attempting.set()
        with contender:
            entered.set()
            assert contender.held_path == os.path.realpath(file)

    with ThreadPoolExecutor(max_workers=1) as pool:
        with holder:
            future = pool.submit(acquire)
            assert attempting.wait(2)
            assert not entered.wait(0.15)
        future.result(timeout=3)
    assert entered.is_set()


@pytest.mark.parametrize('error', [RuntimeError('callback'), KeyboardInterrupt(), RegistryLockBusyError('callback')])
def test_callback_error(tmp_path, error):
    lock = RegistryLock(tmp_path / '.experiment')
    with pytest.raises(type(error)) as caught:
        with lock:
            raise error
    assert caught.value is error
    with lock:
        pass
