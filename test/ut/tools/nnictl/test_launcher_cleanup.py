# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

import os
import subprocess
import sys
from types import SimpleNamespace
from unittest.mock import Mock, call

import pytest

from nni.experiment import launcher as modern
from nni.tools.nnictl import legacy_launcher as legacy
from nni.tools.nnictl._launcher_cleanup import _cleanup_failed_launch


@pytest.mark.parametrize('kill_error,wait_error', [
    (None, None), (OSError('kill'), None),
    (None, subprocess.TimeoutExpired('manager', 5)),
    (OSError('kill'), subprocess.TimeoutExpired('manager', 5)),
    (None, KeyboardInterrupt()),
], ids=['normal', 'kill-error', 'wait-timeout', 'both-errors', 'wait-interrupted'])
def test_owned_handle_cleanup(kill_error, wait_error):
    process = Mock(spec=subprocess.Popen)
    process.kill.side_effect = kill_error
    process.wait.side_effect = wait_error
    primary = RuntimeError('registration failed')
    cause = OSError('registry failure')
    primary.__cause__ = cause
    _cleanup_failed_launch(process, primary)
    assert process.mock_calls == [call.kill(), call.wait(timeout=5)]
    assert primary.__cause__ is cause
    notes = getattr(primary, '__notes__', [])
    assert len(notes) == int(kill_error is not None) + int(wait_error is not None)
    if kill_error is not None:
        assert 'Failed to kill' in notes[0]
    if wait_error is not None:
        assert 'Failed to reap' in notes[-1]


@pytest.mark.parametrize('exited', [False, True], ids=['live', 'exited'])
def test_reaps_real_child(exited):
    process = subprocess.Popen([sys.executable, '-I', '-B', '-c',
                                'pass' if exited else 'import time; time.sleep(60)'])
    try:
        if exited:
            # Observe exit without reaping on POSIX. On other platforms wait for
            # exit first; repeated cleanup of a completed handle is still safe.
            if hasattr(os, 'waitid') and hasattr(os, 'WNOWAIT'):
                import time
                deadline = time.monotonic() + 5
                while os.waitid(os.P_PID, process.pid, os.WEXITED | os.WNOHANG | os.WNOWAIT) is None:
                    assert time.monotonic() < deadline
                    time.sleep(0.01)
            else:
                process.wait(timeout=5)
        primary = RuntimeError('registration failed')
        _cleanup_failed_launch(process, primary)
        assert process.returncode is not None
        assert not getattr(primary, '__notes__', [])
        if os.name == 'posix':
            with pytest.raises(ChildProcessError):
                os.waitpid(process.pid, os.WNOHANG)
    finally:
        if process.poll() is None:
            process.kill()
        process.wait(timeout=5)


@pytest.mark.parametrize('kind', ['modern', 'legacy'])
@pytest.mark.parametrize('failure', ['constructor', 'add', 'interrupt'])
def test_registration_primary_preserved(kind, failure, monkeypatch, tmp_path):
    primary = KeyboardInterrupt('interrupted') if failure == 'interrupt' else OSError('registry')
    process = Mock(spec=subprocess.Popen)
    process.pid = 123
    process.kill.side_effect = OSError('cleanup')
    registry = Mock()
    registry.add_experiment.side_effect = primary
    factory = Mock(return_value=registry)
    if failure == 'constructor':
        factory.side_effect = primary
    work = tmp_path / 'work'
    log = work / 'fixture' / 'log'
    log.mkdir(parents=True)
    (log / 'nnictl_stderr.log').write_bytes(b'\xff')
    downstream = Mock(side_effect=AssertionError('unexpected setup'))
    if kind == 'modern':
        monkeypatch.setattr(modern, 'Experiments', factory)
        monkeypatch.setattr(modern, '_start_rest_server', lambda *a: process)
        monkeypatch.setattr(modern, '_ensure_port_idle', lambda *a: None)
        monkeypatch.setattr(modern, '_check_rest_server', lambda *a, **k: None)
        monkeypatch.setattr(modern.rest, 'post', downstream)
        config = SimpleNamespace(experiment_working_directory=str(work), experiment_name='fixture',
                                 training_service=SimpleNamespace(platform='local'), log_level='info')
        launch = lambda: modern.start_experiment('create', 'fixture', config, 8080, False,
                                                  SimpleNamespace(value='detach'), None)
    else:
        monkeypatch.setattr(legacy, 'Experiments', factory)
        monkeypatch.setattr(legacy, 'start_rest_server', lambda *a: (process, 123))
        monkeypatch.setattr(legacy, 'check_rest_server', downstream)
        args = SimpleNamespace(port=8080, foreground=False, debug=False, url_prefix=None)
        config = {'experimentWorkingDirectory': str(work), 'trainingService': {'platform': 'local'}}
        launch = lambda: legacy.launch_experiment(args, config, 'create', 'fixture', 2)
    with pytest.raises(type(primary)) as caught:
        launch()
    assert caught.value is primary
    factory.assert_called_once_with()
    assert registry.add_experiment.call_count == int(failure != 'constructor')
    assert registry.update_experiment.call_count == 0
    assert registry.remove_experiment.call_count == 0
    assert process.mock_calls == [call.kill(), call.wait(timeout=5)]
    downstream.assert_not_called()
    assert any('Failed to kill' in note for note in primary.__notes__)
    if kind == 'modern':
        assert any('Failed to report' in note for note in primary.__notes__)


@pytest.mark.parametrize('prefix', [None, 'fixture-prefix'])
def test_legacy_manager_uses_current_interpreter(prefix, monkeypatch, tmp_path):
    # Exercise real command construction; do not start a manager in this unit test.
    package = SimpleNamespace(__path__=[str(tmp_path)])
    monkeypatch.setitem(sys.modules, 'nni_node', package)
    monkeypatch.setattr(legacy, 'detect_port', lambda _port: False)
    monkeypatch.setattr(legacy, 'get_log_path', lambda _id: (str(tmp_path / 'out'), str(tmp_path / 'err')))
    prefix_setter = Mock()
    monkeypatch.setattr(legacy, 'set_prefix_url', prefix_setter)
    spawn = Mock()
    monkeypatch.setattr(legacy, 'Popen', spawn)
    proc, start = legacy.start_rest_server(8081, 'local', 'create', 'fixture', False,
                                          str(tmp_path), 'debug', prefix)
    assert proc is spawn.return_value and type(start) is int
    spawn.assert_called_once()
    argv = spawn.call_args.args[0]
    assert argv.count('--python-interpreter') == 1
    assert argv[argv.index('--python-interpreter') + 1] == sys.executable
    assert ('--url-prefix' in argv) == (prefix is not None)
    if prefix is not None:
        assert argv[argv.index('--url-prefix') + 1] == prefix
        prefix_setter.assert_called_once_with(prefix)
    else:
        prefix_setter.assert_not_called()
