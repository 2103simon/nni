#!/usr/bin/env python3
"""Replace the venv seed pip with an exact verified wheel before other installs."""
import hashlib
import importlib.metadata
import pathlib
import subprocess
import sys
import tempfile

VERSION = "26.2.2"
SHA256 = "fd7f4dfa8190e014013b9f08f3e973f4e4c26ffd179a204895533a7254813a70"
assert sys.prefix != sys.base_prefix, "refuse to change system Python"
assert (3, 11) <= sys.version_info[:2] < (3, 16)

def pip(*args):
    subprocess.run([sys.executable, "-I", "-m", "pip", "--isolated",
                    "--disable-pip-version-check", *args], check=True, timeout=180)

with tempfile.TemporaryDirectory(prefix="nni-pip-bootstrap-") as directory:
    pip("download", "--only-binary=:all:", "--no-deps", "--no-cache-dir",
        "--index-url", "https://pypi.org/simple", "--dest", directory, "pip==" + VERSION)
    wheel = pathlib.Path(directory) / ("pip-" + VERSION + "-py3-none-any.whl")
    assert hashlib.sha256(wheel.read_bytes()).hexdigest() == SHA256, "pip wheel SHA256 mismatch"
    pip("install", "--no-index", "--no-deps", "--force-reinstall", str(wheel))
actual = subprocess.check_output([sys.executable, "-I", "-c",
    "import importlib.metadata as m; print(m.version('pip'))"], text=True).strip()
assert actual == VERSION
print("PYTHON_BOOTSTRAP_PIP PASS", actual, SHA256, flush=True)
