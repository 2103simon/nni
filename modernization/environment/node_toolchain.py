# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

"""Acquire the pinned, standalone Linux Node toolchain for modernization builds."""

import hashlib
import os
from pathlib import Path, PurePosixPath
import platform
import posixpath
import re
import stat
import subprocess
import sys
import tarfile
import tempfile
from urllib.request import urlopen


ROOT = Path(__file__).resolve().parents[2]
NODE_VERSION = 'v24.23.0'
NPM_VERSION = '11.21.3'
NODE_SPEC = f'node-{NODE_VERSION}-linux-x64'
ARCHIVE_NAME = NODE_SPEC + '.tar.xz'
URL = f'https://nodejs.org/dist/{NODE_VERSION}/{ARCHIVE_NAME}'
# Published in the official release's signed SHASUMS section:
# https://nodejs.org/en/blog/release/v24.23.0#shasums
SHA256 = '2fc22187ff0f84142061112bb34fa8e1f5161172f0735b8aa98ba45917fa2369'
CACHE = ROOT / 'toolchain' / 'modernization'


def verify_platform():
    if sys.platform != 'linux' or platform.machine() != 'x86_64':
        raise RuntimeError('B02 currently targets Linux x86_64 only')
    glibc = os.confstr('CS_GNU_LIBC_VERSION')
    match = re.fullmatch(r'glibc (\d+)\.(\d+)', glibc or '')
    if not match or tuple(map(int, match.groups())) < (2, 28):
        raise RuntimeError('The selected official Node archive requires glibc >= 2.28')
    kernel = re.match(r'(\d+)\.(\d+)', platform.release())
    if not kernel or tuple(map(int, kernel.groups())) < (4, 18):
        raise RuntimeError('The selected official Node archive requires Linux kernel >= 4.18')


def file_digest(path):
    digest = hashlib.sha256()
    with path.open('rb') as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b''):
            digest.update(chunk)
    return digest.hexdigest()


def verify_archive(path):
    if path.is_symlink() or not path.is_file() or file_digest(path) != SHA256:
        raise ValueError(f'Node archive SHA-256 mismatch or invalid file: {path}')


def download_archive(path):
    print(f'Downloading {URL}', flush=True)
    # Download to a temporary file; only promote it after verification.
    with tempfile.TemporaryDirectory(dir=path.parent) as temp:
        candidate = Path(temp) / ARCHIVE_NAME
        with urlopen(URL, timeout=60) as response, candidate.open('xb') as output:
            if response.geturl() != URL:
                raise ValueError('Unexpected Node download redirect')
            total = 0
            while True:
                chunk = response.read(1024 * 1024)
                if not chunk:
                    break
                total += len(chunk)
                if total > 128 * 1024 * 1024:
                    raise ValueError('Unexpected Node archive size')
                output.write(chunk)
        verify_archive(candidate)
        candidate.rename(path)


def _archive_filter(member, destination):
    # Reject paths outside the expected archive root, including link targets.
    # tarfile.data_filter also checks resolved filesystem paths and file types.
    name = PurePosixPath(member.name)
    if name.is_absolute() or '..' in name.parts or not name.parts or name.parts[0] != NODE_SPEC:
        raise ValueError(f'Unexpected Node archive path: {member.name}')
    if member.issym() or member.islnk():
        link = PurePosixPath(member.linkname)
        if link.is_absolute():
            raise ValueError(f'Absolute Node archive link: {member.name}')
        target = posixpath.normpath(
            posixpath.join(posixpath.dirname(member.name), member.linkname)
            if member.issym() else member.linkname
        )
        if target != NODE_SPEC and not target.startswith(NODE_SPEC + '/'):
            raise ValueError(f'Node archive link escapes expected root: {member.name}')
    elif not (member.isfile() or member.isdir()):
        raise ValueError(f'Unexpected Node archive member type: {member.name}')
    return tarfile.data_filter(member, destination)


def extract_archive(path, destination):
    if not hasattr(tarfile, 'data_filter'):
        raise RuntimeError('A Python patch release with tarfile.data_filter is required')
    with tarfile.open(path, 'r:xz') as archive:
        archive.extractall(destination, filter=_archive_filter)
    root = destination / NODE_SPEC
    if root.is_symlink() or not root.is_dir():
        raise ValueError('Missing expected Node archive root')
    return root


def tree_fingerprint(root):
    """Compare local extracted contents to a fresh extraction of verified bytes."""
    if root.is_symlink() or not root.is_dir():
        raise ValueError(f'Invalid Node toolchain directory: {root}')
    result = {}

    def visit(directory):
        for path in directory.iterdir():
            key = path.relative_to(root).as_posix()
            mode = path.lstat().st_mode
            if stat.S_ISLNK(mode):
                result[key] = ('link', os.readlink(path))
            elif stat.S_ISDIR(mode):
                result[key] = ('directory', stat.S_IMODE(mode))
                visit(path)
            elif stat.S_ISREG(mode):
                result[key] = ('file', stat.S_IMODE(mode), file_digest(path))
            else:
                raise ValueError(f'Unexpected cached toolchain file: {path}')

    visit(root)
    return result


def verify_versions(root):
    node = root / 'bin' / 'node'
    npm = root / 'lib' / 'node_modules' / 'npm' / 'bin' / 'npm-cli.js'
    env = dict(os.environ)
    env.pop('NODE_OPTIONS', None)
    env.pop('NODE_PATH', None)
    env['PATH'] = str(root / 'bin') + os.pathsep + env.get('PATH', '')
    # Invoke npm with this exact Node executable, not a global Node or npm.
    for command, expected in (([node, '--version'], NODE_VERSION),
                              ([node, npm, '--version'], NPM_VERSION)):
        actual = subprocess.run(command, env=env, check=True, text=True,
                                capture_output=True, timeout=30).stdout.strip()
        if actual != expected:
            raise ValueError(f'Toolchain version mismatch: expected {expected}, got {actual}')
        print(actual, flush=True)


def ensure_toolchain(cache=CACHE):
    verify_platform()
    cache = Path(cache).resolve()
    cache.mkdir(parents=True, exist_ok=True)
    archive = cache / ARCHIVE_NAME
    if not archive.exists() and not archive.is_symlink():
        download_archive(archive)
    verify_archive(archive)
    print(f'Verified SHA-256: {SHA256}', flush=True)

    # Re-extract the verified archive into a private temporary directory on
    # every invocation. Warm cache avoids downloads, not integrity checks.
    # Never overwrite or execute a mismatching existing toolchain.
    installed = cache / NODE_SPEC
    with tempfile.TemporaryDirectory(dir=cache) as temp:
        fresh = extract_archive(archive, Path(temp))
        if installed.exists() or installed.is_symlink():
            if tree_fingerprint(installed) != tree_fingerprint(fresh):
                raise ValueError(f'Cached toolchain differs from verified archive: {installed}')
        else:
            fresh.rename(installed)
        verify_versions(installed)

    print(f'Node toolchain: {installed}', flush=True)
    return installed


if __name__ == '__main__':
    ensure_toolchain()
