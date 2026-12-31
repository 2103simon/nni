"""Confined Linux x86_64 locked release prototype. Not a general host installer."""
import hashlib
import json
import os
from pathlib import Path
import platform
import shutil
import subprocess
import sys

ROOT=Path("/source")
OUT=Path("/out")
NODE=Path("/toolchain/bin/node")
MANAGER=ROOT/"ts/nni_manager"
WEBUI=ROOT/"ts/webui"
PROD=ROOT/".locked-production"

def need(ok,message):
    if not ok:
        raise RuntimeError(message)

def digest(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f,"sha256").hexdigest()

def run(args,cwd,seconds=1200,env=None):
    print("LOCKED_RELEASE_COMMAND",cwd,*(str(x) for x in args),flush=True)
    subprocess.run([str(x) for x in args],cwd=cwd,check=True,timeout=seconds,env=env)

def fingerprint(root):
    records={}
    def visit(directory):
        for child in sorted(directory.iterdir()):
            rel=child.relative_to(root).as_posix()
            if rel=="node_modules/.package-lock.json":
                continue
            if child.is_symlink():
                need(child.resolve(strict=True).is_relative_to(root),"escaping or dangling link: "+rel)
                records[rel]=["link",os.readlink(child)]
            elif child.is_dir():
                records[rel]=["dir"]
                visit(child)
            elif child.is_file():
                records[rel]=["file",digest(child),child.stat().st_mode&0o111]
            else:
                raise RuntimeError("unexpected installed file type: "+rel)
    visit(root/"node_modules")
    return len(records),hashlib.sha256(json.dumps(records,sort_keys=True).encode()).hexdigest()

def install(label,target,mode,expected,locks):
    need(not (target/"node_modules").exists(),"not a clean install")
    need({n:digest(target/n) for n in locks}==locks,"input lock differs")
    run([NODE,"/install.cjs",mode,target],target,420)
    need({n:digest(target/n) for n in locks}==locks,"input lock changed")
    entries,h=fingerprint(target)
    need((entries,h)==tuple(expected[1:]),"accepted/renewed complete tree differs: "+label)
    print("LOCKED_RELEASE_TREE PASS",label,expected[0],entries,h,flush=True)

def native(target):
    # Only the two accepted package lifecycle commands. No npm CLI or
    # project .bin PATH lookup. The fully audited manager graph supplies
    # node-gyp13.2.0 and the pinned Node archive supplies local headers.
    gyp=MANAGER/"node_modules/node-gyp/bin/node-gyp.js"
    need(json.loads((gyp.parent.parent/"package.json").read_text())["version"]=="13.2.0","node-gyp identity differs")
    shim=OUT/"bin/node-gyp"
    shim.parent.mkdir(exist_ok=True)
    script='#!/bin/sh\nexec /toolchain/bin/node /source/ts/nni_manager/node_modules/node-gyp/bin/node-gyp.js "$@" --nodedir=/toolchain --python=/usr/bin/python3\n'
    if shim.exists():
        need(shim.read_text()==script,"native shim changed")
    else:
        shim.write_text(script)
        shim.chmod(0o700)
    env=dict(os.environ,PATH=str(shim.parent)+":/usr/bin:/bin",
             npm_config_offline="true",npm_package_config_node_gyp_nodedir="/toolchain",
             npm_package_config_node_gyp_python="/usr/bin/python3",CI_CHECK_FAIL="ssh2")
    for name,version,hook in (("cpu-features","0.0.4","node buildcheck.js > buildcheck.gypi && node-gyp rebuild"),
                              ("ssh2","1.11.0","node install.js")):
        pkg=target/"node_modules"/name
        manifest=json.loads((pkg/"package.json").read_text())
        need(manifest["version"]==version and manifest["scripts"]["install"]==hook,"native hook identity differs")
        need(Path(shutil.which("node",path=env["PATH"])).resolve()==NODE.resolve() and shutil.which("node-gyp",path=env["PATH"])==str(shim),"native PATH differs")
        if name=="cpu-features":
            run([NODE,"-e","const a=require('node:assert/strict');const B=require('buildcheck');const b=new B();a.equal(b.tryCompile('c','int main(){return 0;}'),true);a.equal(b.checkHeader('c','stdio.h'),true);console.log('LOCKED_RELEASE_COMPILER PASS')"],pkg,120,env)
        run(["/bin/sh","-c",hook],pkg,900,env)
        print("LOCKED_RELEASE_NATIVE PASS",target.name,name,flush=True)
    run([NODE,"-e","const a=require('node:assert/strict');a.ok(require('cpu-features')());require('ssh2');for(const p of ['./node_modules/cpu-features/build/Release/cpufeatures.node','./node_modules/ssh2/lib/protocol/crypto/build/Release/sshcrypto.node']){const f=require.resolve(p);require(f);a.ok(require.cache[f]);}console.log('LOCKED_RELEASE_NATIVE_LOAD PASS')"],target,60,env)

def build(release):
    from modernization.environment.locked_packaging import release_version, supported_host
    supported_host()
    semver=release_version(release)
    need(Path.cwd()==ROOT,"locked release requires confined source root")
    need(os.environ.get("NNI_LOCKED_RELEASE")=="1" and not (ROOT/"nni_node").exists() and not PROD.exists(),"invalid release state")
    import socket
    need({name for _,name in socket.if_nameindex()}=={"lo"},"network isolation differs")
    policy=json.loads((OUT/"release-inputs.json").read_text())
    need(policy["release"]==release,"confined release version differs")
    need(digest(NODE)==policy["node_sha256"],"Node identity differs")
    # Disallow accidental npm/npx use even if the host has global versions.
    # Node itself and project node-gyp are invoked by exact paths.
    bindir=OUT/"bin"
    bindir.mkdir()
    (bindir/"node").symlink_to(NODE)
    for name in ("npm","npx"):
        denied=bindir/name
        denied.write_text("#!/bin/sh\nprintf '%s\\n' 'FULL_NPM_CLI_FORBIDDEN_IN_LOCKED_RELEASE' >&2\nexit 99\n")
        denied.chmod(0o700)
    need(os.environ["PATH"].split(":")[0]==str(bindir),"release PATH differs")
    hooks={k:v["version"] for k,v in json.loads((MANAGER/"package-lock.json").read_text())["packages"].items() if v.get("hasInstallScript")}
    need(hooks=={"node_modules/cpu-features":"0.0.4","node_modules/ssh2":"1.11.0"},"native hook inventory differs")
    PROD.mkdir()
    for n in policy["manager"]:
        shutil.copyfile(MANAGER/n,PROD/n)
    install("manager-full",MANAGER,"full",policy["trees"]["manager-full"],policy["manager"])
    install("manager-production",PROD,"production",policy["trees"]["manager-production"],policy["manager"])
    install("webui-full",WEBUI,"full",policy["trees"]["webui-full"],policy["webui"])
    native(MANAGER)
    native(PROD)
    run([NODE,"node_modules/typescript/bin/tsc","--project","tsconfig.json","--noEmitOnError","--incremental","false","--pretty","false"],MANAGER,420)
    run([NODE,"-e","const a=require('node:assert/strict');const w=require('@parcel/watcher');a.equal(typeof w.subscribe,'function');a.ok(Object.keys(require.cache).some(p=>p.endsWith('.node')&&p.includes('@parcel/watcher-linux-x64-glibc')));a.match(require('sass').compileString('.probe { color: red; }').css,/color: red/);console.log('LOCKED_RELEASE_SASS PASS')"],WEBUI,60)
    run([NODE,"node_modules/typescript/bin/tsc","--noEmit","--pretty","false"],WEBUI,420)
    run([NODE,"--max-old-space-size=3072","scripts/productionBuild.js"],WEBUI,1200)
    need((WEBUI/"build/index.html").is_file() and (WEBUI/"build/service-worker.js").is_file(),"WebUI release output missing")
    # Keep production install separate until compilation succeeds. Stage the
    # exact production graph and fresh compiled JS/static assets. No npm
    # install, no unlocked dependency resolution, no copying old build output.
    shutil.copytree(MANAGER/"dist",PROD,dirs_exist_ok=True)
    shutil.copytree(MANAGER/"config",PROD/"config")
    shutil.copyfile(NODE,PROD/"node")
    (PROD/"node").chmod(0o755)
    (PROD/"__init__.py").write_text('"""NNI node.js modules."""\n')
    shutil.copytree(WEBUI/"build",PROD/"static")
    # Match the legacy release package.json version behavior, while keeping
    # the source lock byte-identical. Update only the staged root version.
    manifest=json.loads((PROD/"package.json").read_text())
    lock=json.loads((PROD/"package-lock.json").read_text())
    manifest["version"]=semver
    lock["version"]=semver
    lock["packages"][""]["version"]=semver
    (PROD/"package.json").write_text(json.dumps(manifest,indent=2)+"\n")
    (PROD/"package-lock.json").write_text(json.dumps(lock,indent=2)+"\n")
    for n in ("nni_manager.tsbuildinfo","node_modules/.package-lock.json"):
        (PROD/n).unlink(missing_ok=True)
    need((PROD/"main.js").is_file(),"manager output missing")
    PROD.rename(ROOT/"nni_node")
    print("LOCKED_RELEASE_BUILD_TS PASS",flush=True)
