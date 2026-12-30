# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.
"""Six actual CPU trials using the source SDK and separately staged production manager."""
import json
from pathlib import Path
import shlex
import socket
import subprocess
import sys
import time

from nni.experiment import Experiment

root = Path(sys.argv[1]).resolve()
root.mkdir()
code = root / 'code'
code.mkdir()
(code / 'trial.py').write_text(
    'import nni\n'
    'p = nni.get_next_parameter()\n'
    'nni.report_intermediate_result(p["x"])\n'
    'nni.report_final_result(p["x"] * 10 + p["y"])\n'
)
experiment = Experiment('local')
experiment.config.experiment_name = 'http-migration-final-hpo'
experiment.config.experiment_working_directory = str(root / 'experiments')
experiment.config.trial_code_directory = str(code)
experiment.config.trial_command = shlex.quote(sys.executable) + ' trial.py'
experiment.config.trial_concurrency = 2
experiment.config.max_trial_number = 6
experiment.config.max_experiment_duration = '180s'
experiment.config.tuner.name = 'GridSearch'
experiment.config.tuner.class_args = {'optimize_mode': 'maximize'}
experiment.config.search_space = {'x': {'_type': 'choice', '_value': [1, 2, 3]},
                                  'y': {'_type': 'choice', '_value': [4, 5]}}
port = 18080
try:
    assert experiment.run(port) is True
    assert experiment.get_status() == 'DONE'
    jobs = experiment.list_trial_jobs()
    exported = experiment.export_data()
    assert len(jobs) == len(exported) == 6
    ids = {job.trialJobId for job in jobs}
    assert len(ids) == 6 and all(job.status == 'SUCCEEDED' for job in jobs)
    assert {row.trialJobId for row in exported} == ids
    expected = {(x, y) for x in (1, 2, 3) for y in (4, 5)}
    assert {(row.parameter['x'], row.parameter['y']) for row in exported} == expected
    assert all(row.value == row.parameter['x'] * 10 + row.parameter['y'] for row in exported)
    cli = subprocess.run([sys.executable, '-m', 'nni.tools.nnictl.nnictl',
                          'experiment', 'list', '--all'],
                         check=True, capture_output=True, text=True, timeout=30)
    assert experiment.id in cli.stdout, cli.stdout
    print(cli.stdout)
    metrics = experiment.get_job_metrics()
    assert set(metrics) == ids
    for row in exported:
        finals = [m for m in metrics[row.trialJobId] if m.type == 'FINAL']
        assert len(finals) == 1 and finals[0].data == row.value
    print(json.dumps({'trials': len(ids), 'points': sorted(expected),
                      'final_metrics': sorted(row.value for row in exported)}))
finally:
    experiment.stop()
for _ in range(50):
    with socket.socket() as sock:
        if sock.connect_ex(('127.0.0.1', port)) != 0:
            break
    time.sleep(0.1)
else:
    raise RuntimeError('manager port remained open after stop')
