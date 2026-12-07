# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

"""Registry-only SQLite coordination; never remove the persistent sidecar."""

import os
import sqlite3
import stat
import threading
import time


class RegistryLockBusyError(RuntimeError):
    """BEGIN IMMEDIATE was blocked by another SQLite owner."""


class RegistryLockOwnershipError(RuntimeError):
    """An acquisition or release would violate local ownership."""


def _check_regular_file(path):
    try:
        info = os.lstat(path)
    except FileNotFoundError:
        return
    if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1:
        raise ValueError(f'Unsupported experiment registry file identity: {path}')


def registry_lock_path(file):
    """Resolve the existing parent before joining the literal basename."""
    file = os.fsdecode(file)
    parent, name = os.path.split(file)
    if name in ('', '.', '..'):
        raise ValueError(f'Invalid experiment registry path: {file}')
    parent = os.path.realpath(parent or '.', strict=True)
    if not os.path.isdir(parent):
        raise NotADirectoryError(parent)
    registry = os.path.join(parent, name)
    sidecar = registry + '.sqlite-lock'
    _check_regular_file(registry)
    _check_regular_file(sidecar)
    return sidecar


class _Ownership:
    def __init__(self, owner, key):
        self.owner = owner
        self.key = key
        self.connection = None
        self.transaction = False
        self.close_failed = False
        self.depth = 0


# Per-thread reservations prevent recursive deadlocks. SQLite, not this map,
# excludes other threads and processes. No mutex is held across SQLite calls.
_process_pid = os.getpid()
_owners = {}
_poisoned = set()


def _check_process():
    global _process_pid
    pid = os.getpid()
    if pid != _process_pid:
        if _owners:
            # Keep inherited handles referenced, but never operate on them.
            raise RegistryLockOwnershipError('Registry lock inherited across fork; exec before use')
        _process_pid = pid


def _check_poisoned(sidecar):
    if sidecar in _poisoned:
        raise RegistryLockOwnershipError('Registry lock close failed; restart process before reuse')


def _cleanup(state, primary=None):
    errors = []
    connection = state.connection
    if connection is not None:
        if state.transaction:
            try:
                connection.execute('ROLLBACK')
            except BaseException as error:
                error.add_note('Experiment registry lock rollback failed')
                errors.append(error)
        try:
            connection.close()
        except BaseException as error:
            error.add_note('Experiment registry lock close failed')
            errors.append(error)
            # Release is uncertain. Retain the handle and fail closed locally.
            state.close_failed = True
            _poisoned.add(state.key[1])
        else:
            state.connection = None
        state.transaction = False
    if errors:
        raise BaseExceptionGroup('Experiment registry lock cleanup failed',
                                 ([primary] if primary is not None else []) + errors) from primary


class RegistryLock:
    """Reusable context manager, with one connection per outer acquisition.

    Same-instance nesting is allowed only on the owning thread. Independent
    instances on that thread fail explicitly rather than wait on themselves.
    Other threads contend in SQLite. Paths must remain stable during use.
    """

    def __init__(self, file, *, blocking=True):
        self._file = os.path.join(os.getcwd(), os.fsdecode(file))
        self._blocking = blocking
        self._pid = os.getpid()
        self._local = threading.local()

    def _check_instance(self):
        _check_process()
        if self._pid != os.getpid():
            raise RegistryLockOwnershipError('Registry lock instance inherited across fork')

    @property
    def held_path(self):
        """Canonical registry path only while held by this thread."""
        self._check_instance()
        state = getattr(self._local, 'state', None)
        if state is None or state.depth == 0:
            raise RegistryLockOwnershipError('Registry lock is not held by this thread')
        return state.key[1][:-len('.sqlite-lock')]

    def __enter__(self):
        self._check_instance()
        state = getattr(self._local, 'state', None)
        if state is not None:
            if state.depth == 0:
                raise RegistryLockOwnershipError('Recursive registry lock acquisition or release')
            state.depth += 1
            return self

        sidecar = registry_lock_path(self._file)
        key = (threading.get_ident(), sidecar)
        _check_poisoned(sidecar)
        if key in _owners:
            raise RegistryLockOwnershipError('Recursive registry lock through another instance')
        state = _Ownership(self, key)
        _owners[key] = state
        self._local.state = state
        try:
            while True:
                _check_poisoned(sidecar)
                state.connection = sqlite3.connect(sidecar, timeout=0, isolation_level=None)
                try:
                    state.connection.execute('BEGIN IMMEDIATE')
                    state.transaction = True
                except BaseException as error:
                    busy = isinstance(error, sqlite3.Error) and getattr(error, 'sqlite_errorcode', None) == sqlite3.SQLITE_BUSY
                    _cleanup(state, error)
                    if not busy:
                        raise
                    if not self._blocking:
                        raise RegistryLockBusyError(f'Experiment registry is locked: {sidecar}') from error
                    time.sleep(0.05)
                else:
                    state.depth = 1
                    return self
        except BaseException as error:
            try:
                if state.connection is not None and not state.close_failed:
                    _cleanup(state, error)
            finally:
                # A failed close retains its reservation and handle.
                if state.connection is None:
                    _owners.pop(key)
                del self._local.state
            raise

    def __exit__(self, exc_type, exc, traceback):
        self._check_instance()
        state = getattr(self._local, 'state', None)
        if state is None or state.depth == 0:
            raise RegistryLockOwnershipError('Registry lock is not held by this thread')
        state.depth -= 1
        if state.depth:
            return False
        try:
            _cleanup(state, exc)
        finally:
            if state.connection is None:
                _owners.pop(state.key)
            del self._local.state
        return False
