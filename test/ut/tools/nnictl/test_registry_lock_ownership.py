# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.
"""Registry ownership, fork rejection and cleanup fault regressions."""
import contextlib
import os
import signal
import sqlite3
import threading
import time
import warnings
from unittest.mock import patch

import pytest

from nni.tools.nnictl import registry_lock as m

DATA = b'{"existing":{"sentinel":true}}\n'
CASES = []


def case(fn):
    CASES.append(fn)
    return fn


def expect(kind, fn):
    try:
        fn()
    except kind as exc:
        return exc
    raise AssertionError(f'expected {kind.__name__}')


def held(lock):
    with lock:
        return lock.held_path


def raw_busy(file):
    with contextlib.closing(sqlite3.connect(m.registry_lock_path(file), timeout=0, isolation_level=None)) as db:
        exc = expect(sqlite3.OperationalError, lambda: db.execute('BEGIN IMMEDIATE'))
        assert exc.sqlite_errorcode == sqlite3.SQLITE_BUSY


def acquire(file):
    return held(m.RegistryLock(file, blocking=False))


def start_thread(fn):
    errors = []
    def run():
        try:
            fn()
        except BaseException as exc:
            errors.append(exc)
    thread = threading.Thread(target=run, daemon=True)
    thread.start()
    def finish():
        thread.join(5)
        assert not thread.is_alive(), 'thread did not exit'
        if errors:
            raise errors[0]
    return finish


@case
def nested_and_wrong_thread(file):
    lock = m.RegistryLock(file)
    other = m.RegistryLock(file)
    assert expect(m.RegistryLockOwnershipError, lambda: lock.__exit__(None, None, None))
    with lock:
        with lock:
            assert lock.held_path == str(file)
            expect(m.RegistryLockOwnershipError, lambda: held(other))
            def wrong_thread():
                expect(m.RegistryLockOwnershipError, lambda: lock.held_path)
                expect(m.RegistryLockOwnershipError, lambda: lock.__exit__(None, None, None))
                exc = expect(m.RegistryLockBusyError, lambda: acquire(file))
                assert exc.__cause__.sqlite_errorcode == sqlite3.SQLITE_BUSY
            start_thread(wrong_thread)()
            raw_busy(file)
        raw_busy(file)
        assert lock.held_path == str(file)
    expect(m.RegistryLockOwnershipError, lambda: lock.held_path)
    assert acquire(file) == str(file)


@case
def nested_exception_preserves_outer(file):
    lock = m.RegistryLock(file)
    primary = KeyboardInterrupt('inner')
    with lock:
        def inner():
            with lock:
                raise primary
        assert expect(KeyboardInterrupt, inner) is primary
        raw_busy(file)
    assert acquire(file) == str(file)


def thread_contention(file, same):
    holder = m.RegistryLock(file)
    contender = holder if same else m.RegistryLock(file)
    polling = threading.Event()
    entered = threading.Event()
    real_sleep = time.sleep
    def sleep(interval):
        assert interval == 0.05
        polling.set()
        real_sleep(interval)
    def contend():
        with contender:
            assert contender.held_path == str(file)
            entered.set()
    with patch.object(m.time, 'sleep', sleep):
        finish = None
        try:
            with holder:
                finish = start_thread(contend)
                assert polling.wait(3), 'contender never observed actual BUSY'
                assert not entered.is_set()
                raw_busy(file)
        finally:
            if finish is not None:
                finish()
    assert entered.is_set()
    assert acquire(file) == str(file)


@case
def same_instance_thread_poll(file):
    thread_contention(file, True)


@case
def independent_instance_thread_poll(file):
    thread_contention(file, False)


def fork_check(fn):
    read_fd, write_fd = os.pipe()
    with warnings.catch_warnings(record=True) as caught:
        warnings.simplefilter('always', DeprecationWarning)
        pid = os.fork()
    if pid == 0:
        os.close(read_fd)
        try:
            fn()
            os.write(write_fd, b'PASS')
            os._exit(0)
        except BaseException as exc:
            os.write(write_fd, repr(exc).encode()[:2048])
            os._exit(1)
    os.close(write_fd)
    status = None
    try:
        deadline = time.monotonic() + 5
        while time.monotonic() < deadline:
            got, result = os.waitpid(pid, os.WNOHANG)
            if got == pid:
                status = result
                break
            time.sleep(0.01)
        assert status is not None, 'fork child timed out'
        payload = os.read(read_fd, 4096)
        assert os.WIFEXITED(status) and os.WEXITSTATUS(status) == 0, (status, payload)
        assert payload == b'PASS', payload
    finally:
        if status is None:
            os.kill(pid, signal.SIGKILL)
            os.waitpid(pid, 0)
        os.close(read_fd)
    return [(str(w.message), w.category) for w in caught]


@case
def idle_fork_rejects_inherited_instance(file):
    old = m.RegistryLock(file)
    assert held(old) == str(file)
    def child():
        expect(m.RegistryLockOwnershipError, lambda: held(old))
        expect(m.RegistryLockOwnershipError, lambda: old.held_path)
        expect(m.RegistryLockOwnershipError, lambda: old.__exit__(None, None, None))
        assert acquire(file) == str(file)
    warnings_seen = fork_check(child)
    assert held(old) == str(file)
    return {'fork_warnings': warnings_seen}


@case
def active_fork_rejects_all_inherited_state(file):
    lock = m.RegistryLock(file)
    def child():
        expect(m.RegistryLockOwnershipError, lambda: held(lock))
        expect(m.RegistryLockOwnershipError, lambda: lock.held_path)
        expect(m.RegistryLockOwnershipError, lambda: lock.__exit__(None, None, None))
        expect(m.RegistryLockOwnershipError, lambda: acquire(file))
        expect(m.RegistryLockOwnershipError, lambda: acquire(file.with_name('.unrelated')))
    with lock:
        warnings_seen = fork_check(child)
        raw_busy(file)
        assert lock.held_path == str(file)
    assert acquire(file) == str(file)
    return {'fork_warnings': warnings_seen}


@case
def fork_with_other_thread_owner(file):
    lock = m.RegistryLock(file)
    ready, release = threading.Event(), threading.Event()
    def holder():
        with lock:
            ready.set()
            assert release.wait(5)
    finish = start_thread(holder)
    try:
        assert ready.wait(3)
        def child():
            expect(m.RegistryLockOwnershipError, lambda: held(lock))
            expect(m.RegistryLockOwnershipError, lambda: acquire(file))
        warnings_seen = fork_check(child)
        raw_busy(file)
    finally:
        release.set()
        finish()
    assert acquire(file) == str(file)
    return {'fork_warnings': warnings_seen}


@case
def fork_with_polling_reservation(file):
    owner = sqlite3.connect(m.registry_lock_path(file), timeout=0, isolation_level=None)
    owner.execute('BEGIN IMMEDIATE')
    polling, resume = threading.Event(), threading.Event()
    main_ident = threading.get_ident()
    real_sleep = time.sleep
    def pause(interval):
        if threading.get_ident() == main_ident:
            return real_sleep(interval)
        assert interval == 0.05
        polling.set()
        assert resume.wait(5), 'poll release timeout'
    lock = m.RegistryLock(file)
    def contend():
        assert held(lock) == str(file)
    with patch.object(m.time, 'sleep', pause):
        finish = start_thread(contend)
        try:
            assert polling.wait(3), 'no observed BUSY before fork'
            def child():
                expect(m.RegistryLockOwnershipError, lambda: held(lock))
                expect(m.RegistryLockOwnershipError, lambda: acquire(file))
                expect(m.RegistryLockOwnershipError, lambda: acquire(file.with_name('.unrelated')))
            warnings_seen = fork_check(child)
            raw_busy(file)
        finally:
            owner.close()
            resume.set()
            finish()
    assert acquire(file) == str(file)
    return {'fork_warnings': warnings_seen}


class Proxy:
    def __init__(self, real, events, failures):
        self.real, self.events, self.failures = real, events, failures
    def execute(self, sql):
        self.events.append(sql)
        if sql in self.failures:
            raise self.failures[sql]
        return self.real.execute(sql)
    def close(self):
        self.events.append('close')
        if 'close' in self.failures:
            raise self.failures['close']
        self.real.close()


@contextlib.contextmanager
def faults(failures):
    events, proxies = [], []
    real_connect = sqlite3.connect
    def connect(*args, **kwargs):
        events.append('connect')
        assert kwargs == {'timeout': 0, 'isolation_level': None}
        proxy = Proxy(real_connect(*args, **kwargs), events, failures)
        proxies.append(proxy)
        return proxy
    try:
        with patch.object(m.sqlite3, 'connect', connect):
            yield events, proxies
    finally:
        # Only diagnostic-owned handles, never registry recovery artifacts.
        if 'close' in failures:
            for proxy in proxies:
                proxy.real.close()


def assert_group(group, expected):
    assert isinstance(group, BaseExceptionGroup)
    assert list(group.exceptions) == expected, group.exceptions
    if expected and isinstance(expected[-1], Exception):
        assert any('failed' in note for note in getattr(expected[-1], '__notes__', []))


@case
def rollback_failure_preserves_callback_and_releases(file):
    primary, rollback = KeyboardInterrupt('callback'), RuntimeError('rollback')
    def body():
        with m.RegistryLock(file):
            raise primary
    with faults({'ROLLBACK': rollback}) as (events, _):
        group = expect(BaseExceptionGroup, body)
        assert_group(group, [primary, rollback])
        assert group.__cause__ is primary
        assert events == ['connect', 'BEGIN IMMEDIATE', 'ROLLBACK', 'close']
    assert acquire(file) == str(file)


@case
def both_cleanup_failures_preserve_primary_and_poison(file):
    primary = KeyboardInterrupt('callback')
    rollback, close = RuntimeError('rollback'), RuntimeError('close')
    calls = 0
    lock = m.RegistryLock(file)
    def body():
        nonlocal calls
        with lock:
            calls += 1
            raise primary
    with faults({'ROLLBACK': rollback, 'close': close}) as (events, _):
        group = expect(BaseExceptionGroup, body)
        assert_group(group, [primary, rollback, close])
        assert group.__cause__ is primary
        assert calls == 1
        expect(m.RegistryLockOwnershipError, lambda: held(lock))
        expect(m.RegistryLockOwnershipError, lambda: acquire(file))
        assert events == ['connect', 'BEGIN IMMEDIATE', 'ROLLBACK', 'close']
    # Even after test-only native close, fail closed for this sidecar.
    expect(m.RegistryLockOwnershipError, lambda: acquire(file))


@case
def successful_callback_close_failure_is_terminal(file):
    close = RuntimeError('close')
    calls = 0
    def body():
        nonlocal calls
        with m.RegistryLock(file):
            calls += 1
    with faults({'close': close}) as (events, _):
        group = expect(BaseExceptionGroup, body)
        assert_group(group, [close])
        assert group.__cause__ is None
        assert calls == 1
        expect(m.RegistryLockOwnershipError, lambda: acquire(file))
        assert events == ['connect', 'BEGIN IMMEDIATE', 'ROLLBACK', 'close']


@case
def busy_with_close_failure_is_not_retried(file):
    close = RuntimeError('close')
    with contextlib.closing(sqlite3.connect(m.registry_lock_path(file), timeout=0, isolation_level=None)) as owner:
        owner.execute('BEGIN IMMEDIATE')
        with faults({'close': close}) as (events, _):
            group = expect(BaseExceptionGroup, lambda: held(m.RegistryLock(file)))
            busy = group.exceptions[0]
            assert isinstance(busy, sqlite3.Error) and busy.sqlite_errorcode == sqlite3.SQLITE_BUSY
            assert_group(group, [busy, close])
            assert group.__cause__ is busy
            assert events == ['connect', 'BEGIN IMMEDIATE', 'close']
            expect(m.RegistryLockOwnershipError, lambda: acquire(file))
    expect(m.RegistryLockOwnershipError, lambda: acquire(file))


@case
def nonbusy_begin_failure_closes_once(file):
    failure = sqlite3.OperationalError('permanent injected')
    failure.sqlite_errorcode = sqlite3.SQLITE_IOERR
    with faults({'BEGIN IMMEDIATE': failure}) as (events, _):
        assert expect(sqlite3.OperationalError, lambda: held(m.RegistryLock(file))) is failure
        assert events == ['connect', 'BEGIN IMMEDIATE', 'close']
    assert acquire(file) == str(file)


@case
def interrupt_between_busy_attempts_releases_reservation(file):
    lock = m.RegistryLock(file)
    interrupt = KeyboardInterrupt('poll interrupted')
    with contextlib.closing(sqlite3.connect(m.registry_lock_path(file), timeout=0, isolation_level=None)) as owner:
        owner.execute('BEGIN IMMEDIATE')
        with faults({}) as (events, _):
            def stop(interval):
                assert interval == 0.05
                raise interrupt
            with patch.object(m.time, 'sleep', stop):
                assert expect(KeyboardInterrupt, lambda: held(lock)) is interrupt
            assert events == ['connect', 'BEGIN IMMEDIATE', 'close']
        expect(m.RegistryLockOwnershipError, lambda: lock.held_path)
    assert held(lock) == str(file)


@case
def connect_failure_releases_reservation(file):
    lock = m.RegistryLock(file)
    failure = KeyboardInterrupt('connect interrupted')
    with patch.object(m.sqlite3, 'connect', side_effect=failure) as connect:
        assert expect(KeyboardInterrupt, lambda: held(lock)) is failure
        assert connect.call_count == 1
    assert held(lock) == str(file)


@case
def independent_sidecars_can_nest(file):
    other = file.with_name('.other')
    other.write_bytes(DATA)
    with m.RegistryLock(file):
        assert acquire(other) == str(other)
        raw_busy(file)
    assert other.read_bytes() == DATA
    assert acquire(file) == str(file)



@pytest.mark.parametrize('scenario', CASES, ids=lambda fn: fn.__name__)
def test_registry_lock_ownership(scenario, tmp_path, monkeypatch):
    # The injected close failures deliberately poison process-local state. Real
    # handles are closed by faults() before restoring test-only reservations.
    # Never clear production state in the application or in another test.
    assert not m._owners
    assert not m._poisoned
    monkeypatch.setattr(m, '_owners', {})
    monkeypatch.setattr(m, '_poisoned', set())
    if scenario.__name__.startswith(('idle_fork', 'active_fork', 'fork_with_')) and not hasattr(os, 'fork'):
        pytest.skip('POSIX fork is unavailable; fork acceptance is Linux-scoped')
    file = tmp_path.resolve() / '.experiment'
    file.write_bytes(DATA)
    assert acquire(file) == str(file)
    sidecar = tmp_path / '.experiment.sqlite-lock'
    before = sidecar.stat()
    detail = scenario(file) or {}
    after = sidecar.stat()
    assert (before.st_dev, before.st_ino) == (after.st_dev, after.st_ino)
    assert file.read_bytes() == DATA
    if scenario.__name__ not in ('both_cleanup_failures_preserve_primary_and_poison',
                                 'successful_callback_close_failure_is_terminal',
                                 'busy_with_close_failure_is_not_retried'):
        assert not m._owners
        assert not m._poisoned
    for message, category in detail.get('fork_warnings', []):
        warnings.warn(message, category, stacklevel=1)
