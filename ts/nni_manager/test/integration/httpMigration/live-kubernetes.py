#!/usr/bin/env python3
"""Disposable real Kubernetes API qualification using only runner-local credentials."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys

os.umask(0o077)
repo,tools,out=map(lambda x:Path(x).resolve(),sys.argv[1:])
assert os.environ.get("GITHUB_ACTIONS")=="true" and os.environ.get("RUNNER_OS")=="Linux" and os.getuid()!=0
assert out.is_relative_to(Path(os.environ["RUNNER_TEMP"]).resolve()) and not out.exists()
out.mkdir()
kind=tools/"kind"
kubectl=tools/"kubectl"
admin=out/"admin.json"
cluster="nni-m11"
image="kindest/node:v1.35.0@sha256:452d707d4862f52530247495d180205e029056831160e22870e37e3f6c1ac31f"
ns="nni-live"
env={"HOME":str(out),"PATH":"/usr/bin:/bin","LANG":"C.UTF-8","LC_ALL":"C.UTF-8"}
def run(argv,*,data=None,timeout=120,capture=True):
    return subprocess.run(list(map(str,argv)),input=data,env=env,cwd=out,check=True,timeout=timeout,
        stdout=subprocess.PIPE if capture else None,stderr=subprocess.PIPE if capture else None).stdout
def k(*args,data=None,timeout=120):
    return run([kubectl,"--kubeconfig",admin,"--request-timeout=30s",*args],data=data,timeout=timeout)
def apply(obj):
    k("create","-f","-",data=json.dumps(obj).encode())
def obj(api,kind_,name,**kw):
    return {"apiVersion":api,"kind":kind_,"metadata":{"name":name},**kw}
def namespaced(api,kind_,name,**kw):
    result=obj(api,kind_,name,**kw)
    result["metadata"]["namespace"]=ns
    return result
def crd(group,plural,kind_,versions):
    return obj("apiextensions.k8s.io/v1","CustomResourceDefinition",plural+"."+group,spec={
        "group":group,"scope":"Namespaced","names":{"plural":plural,"singular":plural[:-1],"kind":kind_},
        "versions":[{"name":v,"served":True,"storage":v=="v1","schema":{"openAPIV3Schema":{"type":"object","properties":{
            "spec":{"type":"object","x-kubernetes-preserve-unknown-fields":True},
            "status":{"type":"object","x-kubernetes-preserve-unknown-fields":True}}}}} for v in versions]})
def emit(label,value):
    print(label+" "+json.dumps(value,sort_keys=True),flush=True)
def digest(p):
    with p.open("rb") as f:return hashlib.file_digest(f,"sha256").hexdigest()
summary={"status":"INCOMPLETE","routes":[],"cluster_cleanup":False,"scope":"real disposable API, fixture CRDs, not controller training or live Azure"}
created=False
try:
    stage=repo/"nni_node"
    pipeline=Path(os.environ["RUNNER_TEMP"])/"nni-locked-pipeline"/"evidence"
    build=json.loads((pipeline/"summary.json").read_text())
    assert build["status"]=="PASS" and not build["errors"]
    for label in ("minimal-node","independent-bootstrap","direct-arborist-audit","cold-cache","locked-build-ts","locked-release"):
        assert build["stages"][label]["status"]=="PASS",label
    assert build["stages"]["direct-arborist-audit"]["zero_candidate_scopes"]==6
    assert build["stages"]["locked-build-ts"]["stage_verified"]
    assert digest(stage/"node")=="33a44002e9325102d5c6b62ded489d780fa5de598991538bc3c83187718ce48f"
    assert not (stage/"node_modules/npm").exists()
    assert cluster not in run([kind,"get","clusters"]).decode().splitlines()
    created=True
    cfg=out/"kind.yaml"
    cfg.write_text("kind: Cluster\napiVersion: kind.x-k8s.io/v1alpha4\nnetworking:\n  apiServerAddress: 127.0.0.1\nnodes:\n- role: control-plane\n")
    run([kind,"create","cluster","--name",cluster,"--image",image,"--config",cfg,"--kubeconfig",admin,"--wait","180s"],timeout=420,capture=False)
    admin.chmod(0o600)
    version=json.loads(k("version","-o","json"))
    assert version["serverVersion"]["gitVersion"]=="v1.35.0"
    emit("LIVE_CLUSTER_IDENTITY",{"server":version["serverVersion"]["gitVersion"],"image":image,"node_sha256":digest(stage/"node")})
    apply(obj("v1","Namespace",ns))
    apply(namespaced("v1","ServiceAccount","nni-probe"))
    rules=[
      {"apiGroups":[""],"resources":["configmaps","secrets","persistentvolumeclaims"],"verbs":["create","get"]},
      {"apiGroups":["apps"],"resources":["deployments"],"verbs":["create","get","delete"]},
      {"apiGroups":["kubeflow.org"],"resources":["tfjobs","pytorchjobs"],"verbs":["create","get","deletecollection"]},
      {"apiGroups":["frameworkcontroller.microsoft.com"],"resources":["frameworks"],"verbs":["create","get","deletecollection"]}]
    apply(namespaced("rbac.authorization.k8s.io/v1","Role","nni-probe",rules=rules))
    subject={"kind":"ServiceAccount","name":"nni-probe","namespace":ns}
    apply(namespaced("rbac.authorization.k8s.io/v1","RoleBinding","nni-probe",subjects=[subject],
          roleRef={"apiGroup":"rbac.authorization.k8s.io","kind":"Role","name":"nni-probe"}))
    apply(obj("rbac.authorization.k8s.io/v1","ClusterRole","nni-live-storage-read",rules=[
          {"apiGroups":["storage.k8s.io"],"resources":["storageclasses"],"verbs":["list"]}]))
    apply(obj("rbac.authorization.k8s.io/v1","ClusterRoleBinding","nni-live-storage-read",subjects=[subject],
          roleRef={"apiGroup":"rbac.authorization.k8s.io","kind":"ClusterRole","name":"nni-live-storage-read"}))
    apply(obj("storage.k8s.io/v1","StorageClass","nni-live-fixture",provisioner="microk8s.io/hostpath"))
    versions=["v1alpha2","v1beta1","v1beta2","v1"]
    for group,plural,kind_,vs in (("kubeflow.org","tfjobs","TFJob",versions),("kubeflow.org","pytorchjobs","PyTorchJob",versions),
                                     ("frameworkcontroller.microsoft.com","frameworks","Framework",["v1"])):
        apply(crd(group,plural,kind_,vs))
        k("wait","--for=condition=Established","--timeout=90s","crd/"+plural+"."+group)
    flat=json.loads(k("config","view","--raw","--flatten","--minify","-o","json"))
    selected=flat["clusters"][0]["cluster"]
    assert selected["server"].startswith("https://127.0.0.1:") and selected.get("certificate-authority-data")
    assert not selected.get("insecure-skip-tls-verify")
    token=k("-n",ns,"create","token","nni-probe","--duration=15m").decode().strip()
    assert token and "\n" not in token
    config=out/"scoped.json"
    config.write_text(json.dumps({"apiVersion":"v1","kind":"Config","clusters":[{"name":"cluster","cluster":selected}],
      "users":[{"name":"probe","user":{"token":token}}],"contexts":[{"name":"selected","context":{"cluster":"cluster","user":"probe","namespace":ns}}],"current-context":"selected"}))
    config.chmod(0o600)
    del token
    probe=repo/"ts/nni_manager/test/integration/httpMigration/live-kubernetes.cjs"
    for route in ("direct","http-connect"):
        result=out/(route+".json")
        run([stage/"node",probe,stage,config,result,route],timeout=300,capture=False)
        report=json.loads(result.read_text())
        assert report["status"]=="PASS" and report["route"]==route and report["crd_routes"]==9
        assert len(report["checks"])==19 and len(set(report["checks"]))==19
        assert report["opens"]==report["closes"]
        summary["routes"].append(report)
        emit("LIVE_ROUTE_RECEIPT",report)
    for group,plural in (("kubeflow.org","tfjobs"),("kubeflow.org","pytorchjobs"),("frameworkcontroller.microsoft.com","frameworks")):
        items=json.loads(k("-n",ns,"get",plural+"."+group,"-o","json"))["items"]
        assert len(items)==(2 if plural=="frameworks" else 8)
        assert all(x["metadata"]["labels"]["expId"]=="unrelated" for x in items)
    k("delete","namespace",ns,"--wait=true","--timeout=120s",timeout=150)
    assert not k("get","namespace",ns,"--ignore-not-found","-o","name").strip()
    summary["namespace_cleanup"]=True
    summary["status"]="PASS"
finally:
    if created:
        try:
            run([kind,"delete","cluster","--name",cluster],timeout=180,capture=False)
            assert cluster not in run([kind,"get","clusters"]).decode().splitlines()
            assert not run(["/usr/bin/docker","ps","-aq","--filter","label=io.x-k8s.kind.cluster="+cluster]).strip()
            summary["cluster_cleanup"]=True
        finally:
            for p in out.glob("*.json*"):
                if p.name not in ("direct.json","http-connect.json","summary.json"):
                    p.unlink(missing_ok=True)
            if not summary["cluster_cleanup"]:summary["status"]="INCOMPLETE"
            (out/"summary.json").write_text(json.dumps(summary,sort_keys=True,indent=2)+"\n")
            emit("LIVE_QUALIFICATION_SUMMARY",summary)
    else:
        emit("LIVE_QUALIFICATION_SUMMARY",summary)
assert summary["status"]=="PASS" and summary["cluster_cleanup"] and summary["namespace_cleanup"] and len(summary["routes"])==2
