# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

import subprocess
import sys
from argparse import Namespace
from unittest.mock import Mock

import pytest

from nni.tools._distribution import PackageNotFoundError, version


def test_distribution_metadata(tmp_path, monkeypatch):
    # Use real metadata discovery, without installing a package or depending
    # on whether an NNI distribution happens to be installed in this environment.
    name = 'nni-compatibility-metadata-fixture'
    info = tmp_path / 'nni_compatibility_metadata_fixture-1.2.3.dist-info'
    info.mkdir()
    (info / 'METADATA').write_text(
        'Metadata-Version: 2.1\nName: nni-compatibility-metadata-fixture\nVersion: 1.2.3\n',
        encoding='utf_8'
    )
    monkeypatch.syspath_prepend(str(tmp_path))
    assert version(name) == '1.2.3'
    with pytest.raises(PackageNotFoundError):
        version('nni-compatibility-metadata-nonexistent-fixture')


def test_cli_version(monkeypatch, capsys):
    from nni.tools.nnictl import nnictl

    lookup = Mock(return_value='3.0.0')
    monkeypatch.setattr(nnictl, 'distribution_version', lookup)
    nnictl.nni_info(Namespace(version=True))
    lookup.assert_called_once_with('nni')
    assert capsys.readouterr().out.strip() == '3.0.0'


def test_cli_missing_distribution(monkeypatch):
    from nni.tools.nnictl import nnictl

    lookup = Mock(side_effect=PackageNotFoundError('nni'))
    error = Mock()
    monkeypatch.setattr(nnictl, 'distribution_version', lookup)
    monkeypatch.setattr(nnictl, 'print_error', error)
    nnictl.nni_info(Namespace(version=True))
    lookup.assert_called_once_with('nni')
    error.assert_called_once_with(
        'Get version failed, please use `pip3 list | grep nni` to check nni version!'
    )


def test_cli_help(capsys):
    from nni.tools.nnictl import nnictl

    with pytest.raises(SystemExit) as exc:
        nnictl.get_parser().parse_args(['--help'])
    assert exc.value.code == 0
    assert 'nnictl' in capsys.readouterr().out


@pytest.mark.parametrize('tool', ['trial_keeper', 'trial_runner'])
def test_trial_version_checks(tool, tmp_path):
    # Legacy trial modules read environment variables at import time. Keep
    # their module state and environment out of the parent pytest process.
    # No manager, network requests, real process exit or trial launch.
    script = """
import importlib
import os
import sys
from argparse import Namespace
from unittest.mock import Mock, patch

import nni
from nni.tools._distribution import PackageNotFoundError

os.environ.update(
    NNI_OUTPUT_DIR=sys.argv[2],
    NNI_SYS_DIR=sys.argv[2],
    NNI_PLATFORM='local',
    NNI_EXP_ID='metadata-test',
    NNI_TRIAL_JOB_ID='metadata-test',
    MULTI_PHASE='false',
)
module = importlib.import_module('nni.tools.trial_tool.' + sys.argv[1])
from nni.tools.trial_tool.log_utils import LogType

args = Namespace(nni_manager_version=None)
# trial_runner normally initializes these logging globals in __main__.
with patch.object(module, 'LogType', LogType, create=True), \\
     patch.object(module, 'nni_log', Mock(), create=True), \\
     patch.object(module, 'distribution_version', return_value='3.0.0') as lookup:
    module.check_version(args)
    lookup.assert_called_once_with('nni')
    module.nni_log.assert_called_once_with(LogType.Warning, 'Skipping version check!')

with patch.object(module, 'LogType', LogType, create=True), \\
     patch.object(module, 'nni_log', Mock(), create=True), \\
     patch.object(module, 'distribution_version', side_effect=PackageNotFoundError('nni')), \\
     patch.object(module.os, '_exit', side_effect=SystemExit(1)) as exit_process:
    try:
        module.check_version(args)
    except SystemExit as exc:
        assert exc.code == 1
    else:
        raise AssertionError('missing distribution must terminate the trial tool')
    exit_process.assert_called_once_with(1)
    module.nni_log.assert_called_once_with(LogType.Error, 'Package nni does not exist!')
"""
    result = subprocess.run(
        [sys.executable, '-c', script, tool, str(tmp_path)],
        capture_output=True, text=True, timeout=30
    )
    assert result.returncode == 0, result.stdout + result.stderr
