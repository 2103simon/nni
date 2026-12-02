# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

"""Offline tests for B02 acquisition and cache integrity."""

from io import BytesIO
import shutil
import subprocess
import tarfile
from unittest.mock import Mock

import pytest

from modernization.environment import node_toolchain as toolchain


def _add_file(archive, name, data=b'fixture', mode=0o644):
    member = tarfile.TarInfo(name)
    member.size = len(data)
    member.mode = mode
    archive.addfile(member, BytesIO(data))


@pytest.fixture
def offline_archive(tmp_path, monkeypatch):
    source = tmp_path / 'fixture.tar.xz'
    root = toolchain.NODE_SPEC
    with tarfile.open(source, 'w:xz') as archive:
        _add_file(archive, root + '/bin/node', mode=0o755)
        _add_file(archive, root + '/lib/node_modules/npm/bin/npm-cli.js')
        link = tarfile.TarInfo(root + '/bin/npm')
        link.type = tarfile.SYMTYPE
        link.linkname = '../lib/node_modules/npm/bin/npm-cli.js'
        archive.addfile(link)
    monkeypatch.setattr(toolchain, 'SHA256', toolchain.file_digest(source))
    monkeypatch.setattr(toolchain, 'verify_platform', Mock())
    monkeypatch.setattr(toolchain, 'verify_versions', Mock())
    download = Mock(side_effect=lambda path: shutil.copyfile(source, path))
    monkeypatch.setattr(toolchain, 'download_archive', download)
    return tmp_path / 'cache', download


def test_cold_and_warm_cache(offline_archive):
    cache, download = offline_archive
    root = toolchain.ensure_toolchain(cache)
    assert (root / 'bin/node').read_bytes() == b'fixture'
    assert (root / 'bin/npm').is_symlink()
    assert (root / 'bin/npm').read_bytes() == b'fixture'
    assert toolchain.ensure_toolchain(cache) == root
    download.assert_called_once()
    assert toolchain.verify_versions.call_count == 2


def test_corrupt_cached_archive(offline_archive):
    cache, _ = offline_archive
    toolchain.ensure_toolchain(cache)
    (cache / toolchain.ARCHIVE_NAME).write_bytes(b'corrupt')
    toolchain.verify_versions.reset_mock()
    with pytest.raises(ValueError, match='SHA-256'):
        toolchain.ensure_toolchain(cache)
    toolchain.verify_versions.assert_not_called()


def test_modified_extracted_cache(offline_archive):
    cache, _ = offline_archive
    root = toolchain.ensure_toolchain(cache)
    (root / 'bin/node').write_bytes(b'changed')
    toolchain.verify_versions.reset_mock()
    with pytest.raises(ValueError, match='differs from verified archive'):
        toolchain.ensure_toolchain(cache)
    toolchain.verify_versions.assert_not_called()


@pytest.mark.parametrize('kind', ['traversal', 'wrong-root', 'escaping-link', 'fifo'])
def test_reject_unsafe_archive(tmp_path, kind):
    archive_path = tmp_path / 'unsafe.tar.xz'
    root = toolchain.NODE_SPEC
    with tarfile.open(archive_path, 'w:xz') as archive:
        if kind == 'traversal':
            _add_file(archive, root + '/../escape')
        elif kind == 'wrong-root':
            _add_file(archive, 'other/file')
        elif kind == 'escaping-link':
            member = tarfile.TarInfo(root + '/bin/npm')
            member.type = tarfile.SYMTYPE
            member.linkname = '../../escape'
            archive.addfile(member)
        else:
            member = tarfile.TarInfo(root + '/fifo')
            member.type = tarfile.FIFOTYPE
            archive.addfile(member)
    destination = tmp_path / 'extract'
    destination.mkdir()
    with pytest.raises(ValueError):
        toolchain.extract_archive(archive_path, destination)
    assert not (destination / 'escape').exists()


@pytest.mark.parametrize('versions', [
    ['v0.0.0'],
    [toolchain.NODE_VERSION, '0.0.0'],
])
def test_reject_version_mismatch(tmp_path, monkeypatch, versions):
    run = Mock(side_effect=[
        subprocess.CompletedProcess([], 0, stdout=value + '\n')
        for value in versions
    ])
    monkeypatch.setattr(toolchain.subprocess, 'run', run)
    with pytest.raises(ValueError, match='version mismatch'):
        toolchain.verify_versions(tmp_path)
    assert run.call_args_list[0].args[0][0] == tmp_path / 'bin/node'


def test_reject_unsupported_architecture(monkeypatch):
    monkeypatch.setattr(toolchain.platform, 'machine', lambda: 'aarch64')
    with pytest.raises(RuntimeError, match='Linux x86_64'):
        toolchain.verify_platform()
