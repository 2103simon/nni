# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

"""Registry-only snapshot and atomic publication under a held RegistryLock."""

import os
import secrets
import stat

from .registry_json import parse_registry, serialize_registry
from .registry_lock import RegistryLock


class RegistryPublicationError(RuntimeError):
    """A publication failed; published/durable describe confirmed operations.

    Published is None if a replacement error leaves identity uncertain.
    Durable means both file and directory fsync returned, not power-loss proof.

    Lock release is the caller's responsibility. The cause preserves the original
    failure and any secondary cleanup failures. Never replay a mutation on error.
    """

    def __init__(self, phase, published, durable):
        super().__init__(f'Experiment registry publication failed: {phase}; '
                         f'published={published}; durable={durable}')
        self.phase = phase
        self.published = published
        self.durable = durable


def _identity(info):
    return info.st_dev, info.st_ino


def _regular(info):
    if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1:
        raise ValueError('Unsupported experiment registry file identity')


def _stat_at(directory, name):
    try:
        return os.stat(name, dir_fd=directory, follow_symlinks=False)
    except FileNotFoundError:
        return None


def _same_entry(directory, name, expected):
    current = _stat_at(directory, name)
    if current is None and expected is None:
        return
    if current is None or expected is None or _identity(current) != _identity(expected):
        raise ValueError('Experiment registry identity changed')
    _regular(current)


def _read(directory, name, *, publication=False):
    info = _stat_at(directory, name)
    if info is None:
        return None, None
    _regular(info)
    fd = os.open(name, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK, dir_fd=directory)
    try:
        opened = os.fstat(fd)
        _regular(opened)
        if _identity(opened) != _identity(info):
            raise ValueError('Experiment registry identity changed')
        if publication:
            if opened.st_mode & 0o7000 or os.listxattr(fd):
                raise ValueError('Unsupported experiment registry metadata')
        chunks = []
        while True:
            chunk = os.read(fd, 65536)
            if not chunk:
                break
            chunks.append(chunk)
        _same_entry(directory, name, opened)
        raw = b''.join(chunks)
    except BaseException as primary:
        try:
            os.close(fd)
        except BaseException as cleanup:
            raise BaseExceptionGroup('Registry read and close failed', [primary, cleanup]) from primary
        raise
    else:
        os.close(fd)
        return raw, opened


def _open_directory(lock):
    parent, name = os.path.split(lock.held_path)
    return os.open(parent, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW), name


def read_registry(lock: RegistryLock) -> tuple[bytes | None, dict]:
    """Return exact snapshot bytes and validated mapping; only absence is empty."""
    directory, name = _open_directory(lock)
    try:
        raw, _ = _read(directory, name)
        result = raw, {} if raw is None else parse_registry(raw)
    except BaseException as primary:
        try:
            os.close(directory)
        except BaseException as cleanup:
            raise BaseExceptionGroup('Registry read and directory close failed', [primary, cleanup]) from primary
        raise
    else:
        os.close(directory)
        return result


def _write_all(fd, raw):
    remaining = memoryview(raw)
    while remaining:
        count = os.write(fd, remaining)
        if count <= 0 or count > len(remaining):
            raise OSError('Incomplete experiment registry write')
        remaining = remaining[count:]


def _metadata(fd, existing):
    mode = 0o600 if existing is None else stat.S_IMODE(existing.st_mode)
    info = os.fstat(fd)
    if existing is not None and (info.st_uid, info.st_gid) != (existing.st_uid, existing.st_gid):
        os.fchown(fd, existing.st_uid, existing.st_gid)
    os.fchmod(fd, mode)
    info = os.fstat(fd)
    _regular(info)
    if stat.S_IMODE(info.st_mode) != mode or os.listxattr(fd):
        raise ValueError('Cannot preserve supported experiment registry metadata')
    if existing is not None and (info.st_uid, info.st_gid) != (existing.st_uid, existing.st_gid):
        raise ValueError('Cannot preserve experiment registry ownership')


def publish_registry(lock: RegistryLock, value: dict) -> None:
    """Publish validated data, with no retry, while the caller owns the lock.

    Linux stable-parent protocol; special bits and detected xattrs/ACLs are
    rejected before replacement. Not a defense against concurrent hostile
    directory changes. No orphan promotion or deletion of other temp files.
    """
    # Fail ownership checks before doing anything, including serialization.
    lock.held_path
    directory = fd = None
    temp = None
    owned = None
    published = durable = False
    replace_attempted = False
    phase = 'serialize'
    primary = None
    cleanup_errors = []
    try:
        raw = serialize_registry(value)
        phase = 'read'
        directory, name = _open_directory(lock)
        original, existing = _read(directory, name, publication=True)
        if original is not None:
            parse_registry(original)
        phase = 'create'
        temp_name = name + '.tmp-' + secrets.token_hex(16)
        fd = os.open(temp_name, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW,
                     0o600, dir_fd=directory)
        temp = temp_name  # only after successful exclusive creation
        owned = os.fstat(fd)
        phase = 'write'
        _write_all(fd, raw)
        phase = 'metadata'
        _metadata(fd, existing)
        phase = 'file-sync'
        os.fsync(fd)
        phase = 'file-close'
        closing, fd = fd, None  # close errors must not cause a second close
        os.close(closing)
        phase = 'replace'
        _same_entry(directory, name, existing)
        _same_entry(directory, temp, owned)
        replace_attempted = True
        os.replace(temp, name, src_dir_fd=directory, dst_dir_fd=directory)
        published = True
        temp = None
        phase = 'directory-sync'
        os.fsync(directory)
        durable = True
    except BaseException as error:
        primary = error
        if replace_attempted and not published:
            # A signal/error may arrive after rename completed but before the
            # return is recorded. Reconcile by inode, never replay or restore.
            try:
                current = _stat_at(directory, name)
                if current is not None and _identity(current) == _identity(owned):
                    _regular(current)
                    published = True
                    temp = None
                else:
                    _same_entry(directory, name, existing)
                    _same_entry(directory, temp, owned)
            except BaseException as reconciliation:
                published = None
                reconciliation.add_note('Experiment registry replacement outcome uncertain')
                cleanup_errors.append(reconciliation)
    finally:
        if fd is not None:
            try:
                os.close(fd)
            except BaseException as error:
                error.add_note('Experiment registry temporary file close failed')
                cleanup_errors.append(error)
        if temp is not None and published is False:
            try:
                # If ownership cannot be verified, leave the orphan untouched.
                if owned is None:
                    raise ValueError('Cannot verify temporary registry identity')
                _same_entry(directory, temp, owned)
                os.unlink(temp, dir_fd=directory)
            except BaseException as error:
                error.add_note('Experiment registry temporary file cleanup failed')
                cleanup_errors.append(error)
        if directory is not None:
            try:
                os.close(directory)
            except BaseException as error:
                error.add_note('Experiment registry directory close failed')
                if primary is None and not cleanup_errors:
                    phase = 'directory-close'
                cleanup_errors.append(error)
    if primary is not None or cleanup_errors:
        causes = ([primary] if primary is not None else []) + cleanup_errors
        cause = causes[0] if len(causes) == 1 else BaseExceptionGroup('Registry publication and cleanup failures', causes)
        raise RegistryPublicationError(phase, published, durable) from cause
