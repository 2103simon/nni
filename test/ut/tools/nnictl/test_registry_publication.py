# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

import os
import stat

import pytest

from nni.tools.nnictl import registry_publication as publication
from nni.tools.nnictl.registry_json import RegistryDataError, serialize_registry
from nni.tools.nnictl.registry_lock import RegistryLock, RegistryLockOwnershipError, registry_lock_path
from nni.tools.nnictl.registry_publication import RegistryPublicationError, publish_registry, read_registry


OLD = b'{"old":{"status":"STOPPED","unknown":[null,true,"\\u00e9"]},"legacy":["N/A",42]}'
NEW = {'old': {'status': 'STOPPED', 'unknown': [None, True, '\u00e9']},
       'legacy': ['N/A', 42], 'new': {'port': 'N/A', 'status': 'RUNNING'}}


@pytest.fixture
def registry(tmp_path):
    root = tmp_path / '[literal] {braces} space'
    root.mkdir()
    return root / '.experiment'


def _original(registry, mode=0o640):
    registry.write_bytes(OLD)
    registry.chmod(mode)
    return registry.stat()


def _temps(registry):
    return sorted(registry.parent.glob('.experiment.tmp-*'))


def _assert_error(caught, phase, published=False, durable=False):
    error = caught.value
    assert (error.phase, error.published, error.durable) == (phase, published, durable)
    assert error.__cause__ is not None
    return error.__cause__


@pytest.mark.parametrize('mode', [0o600, 0o640, 0o644, 0o660])
def test_existing_metadata_and_exact_bytes(registry, mode):
    before = _original(registry, mode)
    lock = RegistryLock(registry)
    with lock:
        raw, value = read_registry(lock)
        assert raw == OLD and value['legacy'] == ['N/A', 42]
        sidecar = os.stat(registry_lock_path(registry))
        publish_registry(lock, NEW)
        assert read_registry(lock) == (serialize_registry(NEW), NEW)
        after = registry.stat()
        assert (after.st_uid, after.st_gid, stat.S_IMODE(after.st_mode)) == (before.st_uid, before.st_gid, mode)
        assert (after.st_dev, after.st_ino) != (before.st_dev, before.st_ino)
        assert _temps(registry) == []
    with lock:
        current = os.stat(registry_lock_path(registry))
        assert (current.st_dev, current.st_ino) == (sidecar.st_dev, sidecar.st_ino)
        assert read_registry(lock)[1] == NEW


@pytest.mark.parametrize('mask', [0o000, 0o027, 0o777])
def test_missing_registry_cold_mode(registry, mask):
    with RegistryLock(registry) as lock:
        assert read_registry(lock) == (None, {})
        assert not registry.exists()
        old = os.umask(mask)
        try:
            publish_registry(lock, {})
        finally:
            os.umask(old)
        assert read_registry(lock) == (b'{}', {})
        assert stat.S_IMODE(registry.stat().st_mode) == 0o600
        assert _temps(registry) == []


def test_existing_empty_mapping_and_orphan(registry):
    registry.write_bytes(b'{}')
    orphan = registry.with_name('.experiment.tmp-abandoned')
    orphan.write_bytes(b'untrusted incomplete old bytes')
    inode = orphan.stat().st_ino
    with RegistryLock(registry) as lock:
        assert read_registry(lock) == (b'{}', {})
        publish_registry(lock, NEW)
        assert read_registry(lock)[1] == NEW
    assert orphan.read_bytes() == b'untrusted incomplete old bytes'
    assert orphan.stat().st_ino == inode and _temps(registry) == [orphan]


def test_unheld_lock_does_not_create(registry):
    lock = RegistryLock(registry)
    with pytest.raises(RegistryLockOwnershipError):
        read_registry(lock)
    with pytest.raises(RegistryLockOwnershipError):
        publish_registry(lock, NEW)
    assert list(registry.parent.iterdir()) == []


@pytest.mark.parametrize('raw', [b'', b' ', b'{', b'[]', b'null', b'{"a":1,"a":2}', b'{"a":NaN}', b'{"__nni_obj__":null}'])
def test_invalid_existing_is_never_replaced(registry, raw):
    registry.write_bytes(raw)
    before = registry.stat()
    with RegistryLock(registry) as lock:
        with pytest.raises(RegistryDataError):
            read_registry(lock)
        with pytest.raises(RegistryPublicationError) as caught:
            publish_registry(lock, NEW)
        assert isinstance(_assert_error(caught, 'read'), RegistryDataError)
    assert registry.read_bytes() == raw and registry.stat().st_ino == before.st_ino
    assert _temps(registry) == []


def test_invalid_mutation_before_temp_creation(registry):
    before = _original(registry)
    with RegistryLock(registry) as lock:
        with pytest.raises(RegistryPublicationError) as caught:
            publish_registry(lock, {'bad': float('nan')})
        assert isinstance(_assert_error(caught, 'serialize'), RegistryDataError)
    assert registry.read_bytes() == OLD and registry.stat().st_ino == before.st_ino
    assert _temps(registry) == []


@pytest.mark.parametrize('kind', ['symlink', 'hardlink', 'directory', 'fifo'])
def test_identity_change_after_lock_acquisition(registry, kind):
    victim = registry.with_name('victim')
    victim.write_bytes(b'untouched')
    with RegistryLock(registry) as lock:
        if kind == 'symlink':
            registry.symlink_to(victim)
        elif kind == 'hardlink':
            os.link(victim, registry)
        elif kind == 'directory':
            registry.mkdir()
        else:
            os.mkfifo(registry)
        with pytest.raises(ValueError, match='Unsupported'):
            read_registry(lock)
        with pytest.raises(RegistryPublicationError) as caught:
            publish_registry(lock, NEW)
        assert isinstance(_assert_error(caught, 'read'), ValueError)
    assert victim.read_bytes() == b'untouched' and _temps(registry) == []


@pytest.mark.parametrize('mode', [0o4640, 0o2640, 0o1640])
def test_special_mode_fails_closed(registry, mode):
    before = _original(registry, mode)
    assert stat.S_IMODE(before.st_mode) == mode
    with RegistryLock(registry) as lock:
        with pytest.raises(RegistryPublicationError) as caught:
            publish_registry(lock, NEW)
        assert isinstance(_assert_error(caught, 'read'), ValueError)
    assert registry.read_bytes() == OLD and registry.stat().st_ino == before.st_ino
    assert stat.S_IMODE(registry.stat().st_mode) == mode and _temps(registry) == []


def test_existing_xattr_fails_closed(registry):
    before = _original(registry)
    os.setxattr(registry, 'user.nni-test', b'preserve')
    with RegistryLock(registry) as lock:
        with pytest.raises(RegistryPublicationError) as caught:
            publish_registry(lock, NEW)
        assert isinstance(_assert_error(caught, 'read'), ValueError)
    assert registry.read_bytes() == OLD and registry.stat().st_ino == before.st_ino
    assert os.getxattr(registry, 'user.nni-test') == b'preserve' and _temps(registry) == []


@pytest.mark.parametrize('kind', ['regular', 'symlink'])
def test_exclusive_temp_collision_is_not_removed(registry, monkeypatch, kind):
    before = _original(registry)
    temp = registry.with_name('.experiment.tmp-collision')
    victim = registry.with_name('victim')
    victim.write_bytes(b'untouched')
    if kind == 'regular':
        temp.write_bytes(b'other writer bytes')
    else:
        temp.symlink_to(victim)
    inode = temp.lstat().st_ino
    monkeypatch.setattr(publication.secrets, 'token_hex', lambda _n: 'collision')
    with RegistryLock(registry) as lock:
        with pytest.raises(RegistryPublicationError) as caught:
            publish_registry(lock, NEW)
        assert isinstance(_assert_error(caught, 'create'), FileExistsError)
    assert temp.lstat().st_ino == inode and victim.read_bytes() == b'untouched'
    assert temp.read_bytes() == (b'other writer bytes' if kind == 'regular' else b'untouched')
    assert registry.read_bytes() == OLD and registry.stat().st_ino == before.st_ino


def test_short_writes_complete_before_replace(registry, monkeypatch):
    _original(registry)
    real_write = os.write
    writes = []
    def short(fd, data):
        count = real_write(fd, data[:7])
        writes.append(count)
        assert registry.read_bytes() == OLD
        return count
    with RegistryLock(registry) as lock:
        with monkeypatch.context() as patch:
            patch.setattr(publication.os, 'write', short)
            publish_registry(lock, NEW)
        assert len(writes) > 1 and sum(writes) == len(serialize_registry(NEW))
        assert read_registry(lock)[1] == NEW
    assert _temps(registry) == []


@pytest.mark.parametrize('point', ['write', 'zero-write', 'metadata', 'file-sync', 'file-close', 'replace', 'directory-sync', 'directory-close'])
def test_publication_fault_phases(registry, monkeypatch, point):
    before = _original(registry)
    fault = OSError('injected ' + point)
    calls = []
    real_write, real_fsync, real_close = os.write, os.fsync, os.close
    real_replace = os.replace
    def fail(*_args, **_kwargs):
        calls.append(point)
        raise fault
    def write(fd, data):
        real_write(fd, data[:3])
        return fail()
    def sync(fd):
        directory = stat.S_ISDIR(os.fstat(fd).st_mode)
        if directory == (point == 'directory-sync'):
            fail()
        return real_fsync(fd)
    def close(fd):
        info = os.fstat(fd)
        selected = (stat.S_ISDIR(info.st_mode) if point == 'directory-close'
                    else stat.S_ISREG(info.st_mode) and info.st_ino != before.st_ino)
        real_close(fd)
        if selected:
            fail()
    with RegistryLock(registry) as lock:
        with monkeypatch.context() as patch:
            if point == 'write':
                patch.setattr(publication.os, 'write', write)
            elif point == 'zero-write':
                def zero(_fd, _data):
                    calls.append(point)
                    return 0
                patch.setattr(publication.os, 'write', zero)
            elif point == 'metadata':
                patch.setattr(publication.os, 'fchmod', fail)
            elif point in ('file-sync', 'directory-sync'):
                patch.setattr(publication.os, 'fsync', sync)
            elif point in ('file-close', 'directory-close'):
                patch.setattr(publication.os, 'close', close)
            else:
                patch.setattr(publication.os, 'replace', fail)
            with pytest.raises(RegistryPublicationError) as caught:
                publish_registry(lock, NEW)
        published = point in ('directory-sync', 'directory-close')
        phase = 'write' if point == 'zero-write' else point
        cause = _assert_error(caught, phase, published, point == 'directory-close')
        assert cause is fault if point != 'zero-write' else isinstance(cause, OSError)
        assert calls == [point]
        assert registry.read_bytes() == (serialize_registry(NEW) if published else OLD)
        assert (registry.stat().st_ino != before.st_ino) == published
        assert _temps(registry) == []
        assert os.replace is real_replace
    with RegistryLock(registry) as lock:
        assert read_registry(lock)[0] == registry.read_bytes()


def test_combined_primary_and_cleanup_failure(registry, monkeypatch):
    before = _original(registry)
    primary, cleanup = OSError('write failed'), OSError('unlink failed')
    real_write = os.write
    def write(fd, data):
        real_write(fd, data[:3])
        raise primary
    def unlink(*_args, **_kwargs):
        raise cleanup
    with RegistryLock(registry) as lock:
        with monkeypatch.context() as patch:
            patch.setattr(publication.os, 'write', write)
            patch.setattr(publication.os, 'unlink', unlink)
            with pytest.raises(RegistryPublicationError) as caught:
                publish_registry(lock, NEW)
        group = _assert_error(caught, 'write')
        assert isinstance(group, BaseExceptionGroup) and group.exceptions == (primary, cleanup)
        assert registry.read_bytes() == OLD and registry.stat().st_ino == before.st_ino
        orphan, = _temps(registry)
        orphan_raw = orphan.read_bytes()
        assert len(orphan_raw) == 3
        publish_registry(lock, NEW)
        assert orphan.read_bytes() == orphan_raw and _temps(registry) == [orphan]


def test_ownership_preservation_failure(registry, monkeypatch):
    before = _original(registry)
    real_fstat = os.fstat
    fault = PermissionError('injected ownership preservation failure')
    calls = []
    def fstat(fd):
        info = real_fstat(fd)
        if stat.S_ISREG(info.st_mode) and info.st_ino != before.st_ino:
            # Simulate the temporary file inheriting a different group, without
            # requiring a second mapped UID/GID in the test namespace.
            fields = list(info)
            fields[5] = info.st_gid + 1
            return os.stat_result(fields)
        return info
    def chown(fd, uid, gid):
        calls.append((uid, gid))
        assert real_fstat(fd).st_ino != before.st_ino
        raise fault
    with RegistryLock(registry) as lock:
        with monkeypatch.context() as patch:
            patch.setattr(publication.os, 'fstat', fstat)
            patch.setattr(publication.os, 'fchown', chown)
            with pytest.raises(RegistryPublicationError) as caught:
                publish_registry(lock, NEW)
        assert _assert_error(caught, 'metadata') is fault
    assert calls == [(before.st_uid, before.st_gid)]
    assert registry.read_bytes() == OLD and registry.stat().st_ino == before.st_ino
    assert _temps(registry) == []


def test_ownership_mismatch_after_chown_is_rejected(registry, monkeypatch):
    before = _original(registry)
    real_fstat = os.fstat
    calls = []
    def fstat(fd):
        info = real_fstat(fd)
        if stat.S_ISREG(info.st_mode) and info.st_ino != before.st_ino:
            fields = list(info)
            fields[5] = info.st_gid + 1
            return os.stat_result(fields)
        return info
    def chown(_fd, uid, gid):
        calls.append((uid, gid))  # injected no-op, not real ownership change
    with RegistryLock(registry) as lock:
        with monkeypatch.context() as patch:
            patch.setattr(publication.os, 'fstat', fstat)
            patch.setattr(publication.os, 'fchown', chown)
            with pytest.raises(RegistryPublicationError) as caught:
                publish_registry(lock, NEW)
        assert isinstance(_assert_error(caught, 'metadata'), ValueError)
    assert calls == [(before.st_uid, before.st_gid)]
    assert registry.read_bytes() == OLD and registry.stat().st_ino == before.st_ino
    assert _temps(registry) == []


def test_temp_metadata_not_silently_discarded(registry, monkeypatch):
    before = _original(registry)
    real_listxattr = os.listxattr
    def listxattr(fd):
        if os.fstat(fd).st_ino != before.st_ino:
            return ['system.posix_acl_access']
        return real_listxattr(fd)
    with RegistryLock(registry) as lock:
        with monkeypatch.context() as patch:
            patch.setattr(publication.os, 'listxattr', listxattr)
            with pytest.raises(RegistryPublicationError) as caught:
                publish_registry(lock, NEW)
        assert isinstance(_assert_error(caught, 'metadata'), ValueError)
    assert registry.read_bytes() == OLD and registry.stat().st_ino == before.st_ino
    assert _temps(registry) == []


def test_parent_alias_uses_canonical_registry(registry):
    _original(registry)
    child = registry.parent / 'child'
    child.mkdir()
    alias = registry.parent / 'alias'
    alias.symlink_to(child, target_is_directory=True)
    with RegistryLock(str(alias) + '/../.experiment') as lock:
        assert lock.held_path == str(registry)
        assert read_registry(lock)[0] == OLD
        publish_registry(lock, NEW)
    assert registry.read_bytes() == serialize_registry(NEW)
    assert _temps(registry) == []


def test_fsync_order_and_lock_held(registry, monkeypatch):
    _original(registry)
    real_sync, real_replace = os.fsync, os.replace
    events = []
    with RegistryLock(registry) as lock:
        def sync(fd):
            directory = stat.S_ISDIR(os.fstat(fd).st_mode)
            assert lock.held_path == str(registry)
            assert registry.read_bytes() == (serialize_registry(NEW) if directory else OLD)
            events.append('directory-sync' if directory else 'file-sync')
            real_sync(fd)
        def replace(src, dst, **kwargs):
            assert events == ['file-sync']
            assert kwargs['src_dir_fd'] == kwargs['dst_dir_fd']
            assert registry.read_bytes() == OLD
            events.append('replace')
            real_replace(src, dst, **kwargs)
        with monkeypatch.context() as patch:
            patch.setattr(publication.os, 'fsync', sync)
            patch.setattr(publication.os, 'replace', replace)
            publish_registry(lock, NEW)
        assert events == ['file-sync', 'replace', 'directory-sync']
    assert registry.read_bytes() == serialize_registry(NEW)


def test_replace_completed_before_error_is_not_replayed(registry, monkeypatch):
    _original(registry)
    real_replace = os.replace
    fault = OSError('injected error after completed replace')
    calls = []
    def replace(src, dst, **kwargs):
        calls.append('replace')
        real_replace(src, dst, **kwargs)
        raise fault
    with RegistryLock(registry) as lock:
        with monkeypatch.context() as patch:
            patch.setattr(publication.os, 'replace', replace)
            with pytest.raises(RegistryPublicationError) as caught:
                publish_registry(lock, NEW)
        assert _assert_error(caught, 'replace', True, False) is fault
        assert calls == ['replace'] and read_registry(lock)[1] == NEW
    assert _temps(registry) == []


def test_replace_outcome_uncertain_preserves_evidence(registry, monkeypatch):
    _original(registry)
    real_stat = publication._stat_at
    primary, secondary = OSError('replace failed'), OSError('reconciliation failed')
    attempted = False
    def replace(*_args, **_kwargs):
        nonlocal attempted
        attempted = True
        raise primary
    def stat_at(directory, name):
        if attempted:
            raise secondary
        return real_stat(directory, name)
    with RegistryLock(registry) as lock:
        with monkeypatch.context() as patch:
            patch.setattr(publication.os, 'replace', replace)
            patch.setattr(publication, '_stat_at', stat_at)
            with pytest.raises(RegistryPublicationError) as caught:
                publish_registry(lock, NEW)
        group = _assert_error(caught, 'replace', None, False)
        assert isinstance(group, BaseExceptionGroup) and group.exceptions == (primary, secondary)
        assert registry.read_bytes() == OLD
        orphan, = _temps(registry)
        assert orphan.read_bytes() == serialize_registry(NEW)
        publish_registry(lock, NEW)
        assert _temps(registry) == [orphan]
