# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.
"""Installed-wheel local CPU lifecycle: deterministic assertions, no external services."""
import json
import math
from pathlib import Path
import shlex
import socket
import subprocess
import sys
import time

import psutil
from nni.experiment import Experiment

root = Path(sys.argv[1]).resolve()
root.mkdir()
assert Path(__import__("nni").__file__).resolve().is_relative_to(Path(sys.prefix))

def port():
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        return sock.getsockname()[1]

def wait(predicate, label, timeout=100):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        result = predicate()
        if result:
            return result
        time.sleep(0.25)
    raise AssertionError("timed out: " + label)

def no_port(p):
    with socket.socket() as sock:
        sock.settimeout(0.2)
        return sock.connect_ex(("127.0.0.1", p)) != 0

def stop(exp, p):
    # Capture actual owned process identities before stop; no global PID kills.
    owned = []
    if exp._proc is not None:
        try:
            proc = psutil.Process(exp._proc.pid)
            owned = [proc, *proc.children(recursive=True)]
        except psutil.NoSuchProcess:
            pass
    exp.stop()
    assert exp.port is None and exp._proc is None
    wait(lambda: no_port(p), "manager port closed", 15)
    def alive(proc):
        try:
            return proc.is_running() and proc.status() != psutil.STATUS_ZOMBIE
        except psutil.NoSuchProcess:
            return False
    wait(lambda: not any(alive(proc) for proc in owned), "manager/trial process exit", 15)

def create(name, tuner, space, args, trials, body, concurrency=1):
    work = root / name
    work.mkdir()
    code = work / "code"
    code.mkdir()
    (code / "trial.py").write_text(body)
    exp = Experiment("local")
    cfg = exp.config
    cfg.experiment_name = "modernization-" + name
    cfg.experiment_working_directory = str(work / "experiments")
    cfg.trial_code_directory = str(code)
    cfg.trial_command = shlex.quote(sys.executable) + " trial.py"
    cfg.trial_concurrency = concurrency
    cfg.max_trial_number = trials
    cfg.max_experiment_duration = "240s"
    cfg.search_space = space
    cfg.tuner.name = tuner
    cfg.tuner.class_args = args
    return exp

def done(exp):
    status = exp.get_status()
    assert status != "ERROR", "experiment ERROR"
    return status == "DONE"

objective = '''import nni
p = nni.get_next_parameter()
nni.report_intermediate_result(p["x"])
nni.report_final_result((p["x"]-3)**2+(p["y"]+2)**2)
'''
space = {"x":{"_type":"uniform","_value":[-5,5]},
         "y":{"_type":"choice","_value":[-3,-2,-1,0]}}
def validate(exp, count):
    jobs = exp.list_trial_jobs()
    rows = exp.export_data()
    assert len(jobs) == len(rows) == count
    ids = {j.trialJobId for j in jobs}
    assert len(ids) == count and all(j.status == "SUCCEEDED" for j in jobs)
    assert {r.trialJobId for r in rows} == ids
    metrics = exp.get_job_metrics()
    assert set(metrics) == ids
    for row in rows:
        x, y = row.parameter["x"], row.parameter["y"]
        assert -5 <= x <= 5 and y in [-3,-2,-1,0]
        assert math.isclose(row.value, (x-3)**2+(y+2)**2, rel_tol=1e-12, abs_tol=1e-12)
        intermediate = [m for m in metrics[row.trialJobId] if m.type == "PERIODICAL"]
        final = [m for m in metrics[row.trialJobId] if m.type == "FINAL"]
        assert len(intermediate) == len(final) == 1
        assert intermediate[0].data == x and final[0].data == row.value

for name, tuner, args in (
    ("random","Random",{"seed":123}),
    ("tpe","TPE",{"optimize_mode":"minimize","seed":123,"tpe_args":{"n_startup_jobs":2,"constant_liar_type":None}})):
    exp = create(name,tuner,space,args,6,objective)
    p = port()
    try:
        assert exp.run(p, wait_completion=False) is None
        wait(lambda: done(exp), name+" completed")
        validate(exp,6)
        cli = subprocess.run([sys.executable,"-m","nni.tools.nnictl.nnictl","experiment","list","--all"],
                             check=True,capture_output=True,text=True,timeout=30)
        assert exp.id in cli.stdout
    finally:
        stop(exp,p)
    print("LOCAL_LIFECYCLE PASS "+name+" six trials, exact intermediate/final metrics",flush=True)

# Deliberate trial failure and cancellation in the same actual manager.
mixed = '''import nni,time
p = nni.get_next_parameter()
x = p["x"]
nni.report_intermediate_result(x)
if x == 0:
    raise RuntimeError("intentional modernization fixture failure")
if x == 1:
    time.sleep(90)
nni.report_final_result(x*10)
'''
exp = create("failure-cancel","GridSearch",{"x":{"_type":"choice","_value":[0,1,2]}},
             {"optimize_mode":"maximize"},3,mixed,concurrency=2)
p = port()
try:
    exp.start(p)
    def cancellable():
        for job in exp.list_trial_jobs():
            if job.status=="RUNNING" and job.hyperParameters and job.hyperParameters[0].parameters["x"]==1:
                if any(m.type=="PERIODICAL" for m in exp.get_job_metrics(job.trialJobId).get(job.trialJobId,[])):
                    return job.trialJobId
        return None
    cancelled = wait(cancellable,"running trial with intermediate metric")
    exp.kill_trial_job(cancelled)
    wait(lambda: done(exp),"mixed terminal status")
    jobs = exp.list_trial_jobs()
    assert len(jobs)==3
    states = {j.hyperParameters[0].parameters["x"]:j.status for j in jobs}
    assert states=={0:"FAILED",1:"USER_CANCELED",2:"SUCCEEDED"},states
    rows = exp.export_data()
    assert len(rows)==1 and rows[0].parameter=={"x":2} and rows[0].value==20
finally:
    stop(exp,p)
print("LOCAL_LIFECYCLE PASS failure-cancel",json.dumps(states,sort_keys=True),flush=True)

# Stop an unfinished experiment after a durable successful result, reopen by
# ID in a new Experiment object, and continue the original trial budget.
exp = create("resume","GridSearch",{"x":{"_type":"choice","_value":list(range(8))}},
             {"optimize_mode":"maximize"},8,
             'import nni,time\np=nni.get_next_parameter()\ntime.sleep(3)\nnni.report_intermediate_result(p["x"])\nnni.report_final_result(p["x"]*10)\n')
p = port()
try:
    exp.start(p)
    first = wait(lambda: exp.export_data(), "first persisted result")
    before = {r.trialJobId:(r.parameter,r.value) for r in first}
    assert 0<len(before)<8
finally:
    stop(exp,p)
assert exp.has_checkpoint()
resumed = Experiment(None,id=exp.id)
p = port()
try:
    assert resumed.resume(p,wait_completion=False) is None
    wait(lambda: done(resumed),"resumed completed",140)
    after = {r.trialJobId:(r.parameter,r.value) for r in resumed.export_data()}
    assert len(after)>len(before)
    assert all(after[k]==v for k,v in before.items())
    assert all(v==p["x"]*10 for p,v in after.values())
    assert len(resumed.list_trial_jobs())>=len(after)
finally:
    stop(resumed,p)
viewer = Experiment(None,id=exp.id)
p = port()
try:
    viewer.view(p,non_blocking=True)
    wait(lambda: viewer.get_status()=="VIEWED","read-only view")
    assert {r.trialJobId:(r.parameter,r.value) for r in viewer.export_data()}==after
finally:
    stop(viewer,p)
print("LOCAL_LIFECYCLE PASS resume-view",json.dumps({"before":len(before),"after":len(after)}),flush=True)
print("LOCAL_LIFECYCLE_ALL PASS",flush=True)
