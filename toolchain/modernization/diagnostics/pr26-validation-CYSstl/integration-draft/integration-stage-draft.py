# Consolidated milestone 1: materialize the actual manager source tree and overlay
# the accepted candidates. Do not publish production source or claim full acceptance.
import io,tarfile
SUBMISSION_RUN='step-d2a9b3d2b4b2b2b-submission-polling-batch-OCQ1m9'
SUBMISSION_MAN='4d7565f00e477e2858dd609a5b00522dac10e74398e092e71f2f53730a0cdf64'
SUBMISSION_ZIP='a4926dcbf6da640ee6e176a8b0cf3521149cb0bea27e7a5b7050a48c6fe54166'
SUBMISSION_DRIVER='f89045b0118c19fdd6828799c624f7bf214c40b5e5307f0c68a8536481873bbd'
INTEGRATION_DOCS='62c1cd8f89c5f24a231fe555a90aff71ef338256'
submission_root=checked(root,SUBMISSION_RUN)
submission_entries=pinned_manifest(submission_root,'runtime-evidence.sha256',SUBMISSION_MAN,127)
need(submission_entries['driver.sh']==SUBMISSION_DRIVER and safe(submission_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','accepted submission identity differs')
need(ns['gs']('rev-parse',INTEGRATION_DOCS+'^')==CALLER_DOCS and set(ns['gs']('diff','--name-only',CALLER_DOCS,INTEGRATION_DOCS).splitlines())==ns['docs'],'integration docs ancestry differs')

def submission_preserve(label):
    check_artifacts(submission_root,submission_entries,{'runtime-evidence.sha256':SUBMISSION_MAN})
    rows=[]
    for rel,kind,artifact in [('scratch/nni-reusable-binding-candidate','stage_inventory','callsite-compiled.json'),('scratch/tmp','temp_inventory','callsite-tmp-end.json'),('scratch/nni-caller-fixture','stage_inventory','caller-inventory-after.json')]:
        data=inventory(checked(submission_root,rel),kind);actual=sha(canonical(data));need(actual==submission_entries[artifact],'accepted submission physical tree differs '+rel)
        rows.append({'relative':rel,'entries':len(data),'sha256':actual});del data
    write('accepted-submission-'+label+'.json',{'manifest':SUBMISSION_MAN,'artifacts':127,'archive':optional_zip(SUBMISSION_RUN+'.zip',SUBMISSION_ZIP),'inventories':rows})
submission_preserve('before')
source=safe(submission_root,'driver.sh').read_text();blocks=re.findall(r"^python3[^\n]*<<'PY'[^\n]*\n(.*?)^PY$",source,re.M|re.S);need(len(blocks)==2,'submission controller count differs')
submission_ast=ast.parse(blocks[0]);scope={**globals(),'run':submission_root}
exec(compile_nodes([next(n for n in submission_ast.body if isinstance(n,ast.FunctionDef) and n.name=='qualify_callers')]),scope)
report=load(safe(submission_root,'sdk-caller-observations.json'));events=[json.loads(l) for l in safe(submission_root,'sdk-caller-events.jsonl').read_bytes().splitlines()]
result=scope['qualify_callers'](report,events);need(result==load(safe(submission_root,'sdk-caller-summary.json')) and result['qualified']==162,'submission replay differs')
write('accepted-submission-baseline.json',{'status':'HISTORICAL_BASELINE_REVALIDATED_NOT_CURRENT_CREDIT','report':result});del scope,report,events
# The actual production tree is reconstructed in this invocation's scratch, never
# in the integration checkout or any historical candidate. Keep exact source receipts.
accepted=load(safe(submission_root,'callsite-compiled.json'))
accepted_src={k:safe(work,k).read_bytes() for k,v in accepted.items() if v['kind']=='file' and k.endswith('.ts') and not k.startswith(('node_modules/','emitted/'))}
need(len(accepted_src)==35,'accepted source count differs')
tracked={}
for entry in ns['git']('ls-tree','-r','-z',INTEGRATION_DOCS,'--','ts/nni_manager').split(b'\0'):
    if not entry:continue
    meta,full=entry.split(b'\t',1);mode,kind,blob=meta.decode().split();rel=full.decode().removeprefix('ts/nni_manager/')
    need(mode in ('100644','100755') and kind=='blob' and rel not in tracked and not PurePosixPath(rel).is_absolute() and '..' not in PurePosixPath(rel).parts and not rel.startswith(('node_modules/','dist/','emitted/')),'unexpected tracked manager path '+rel)
    tracked[rel]=blob
seen=set()
with tarfile.open(fileobj=io.BytesIO(ns['git']('archive',INTEGRATION_DOCS,'ts/nni_manager')),mode='r:') as tar:
    for member in tar:
        if member.isdir():continue
        need(member.isfile() and member.name.startswith('ts/nni_manager/'),'nonregular manager archive path')
        rel=member.name.removeprefix('ts/nni_manager/');need(rel in tracked and rel not in seen,'unexpected manager archive member '+rel);seen.add(rel)
        raw=tar.extractfile(member).read();need(hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest()==tracked[rel],'manager blob differs '+rel)
        dest=work/rel;dest.parent.mkdir(parents=True,exist_ok=True);need(not dest.is_symlink() and dest.parent.resolve().is_relative_to(work),'manager overlay escapes')
        if rel in ('package.json','package-lock.json'):need(dest.read_bytes()==raw,'approved graph differs '+rel)
        else:dest.write_bytes(raw)
need(seen==set(tracked),'manager tree coverage differs')
for rel,raw in accepted_src.items():
    dest=work/rel;dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(raw)
# Use the exact accepted training-service callers (not the generated JS fixtures).
caller_rows=load(safe(submission_root,'caller-source-identities.json'));need(len(caller_rows)==11,'accepted caller source count differs')
for row in caller_rows:
    rel=row['path'].removeprefix('ts/nni_manager/');raw=safe(submission_root,row['archive']).read_bytes()
    need(sha(raw)==row['sha256']==submission_entries[row['archive']] and tracked[rel]==row['original_git_blob'],'accepted caller source differs '+rel)
    (work/rel).write_bytes(raw)

# Public generated SDK request capture: no private SDK imports and no native HTTP.
# Per-call capture has no shared mutable request state. The public httpApi seam
# terminates with a private sentinel before any network transport can run.
public_builder='''type FactoryMethod = (fields: Readonly<Record<string, unknown>>) => Promise<unknown>;
type Factory = Record<string, FactoryMethod>;
type Constructor = new (configuration: unknown) => Factory;
const sdkRequire = createRequire(__filename);
function invalid(): never { throw new HttpBudgetError('invalid'); }
function createSdkBuilder(origin: string): KubernetesRequestBuilder {
    const sdk = sdkRequire('@kubernetes/client-node') as {
        createConfiguration: (options: unknown) => unknown;
        ServerConfiguration: new (origin: string, variables: object) => unknown;
        AppsV1Api: Constructor; CoreV1Api: Constructor; StorageV1Api: Constructor; CustomObjectsApi: Constructor;
    };
    const families = { apps: sdk.AppsV1Api, core: sdk.CoreV1Api, storage: sdk.StorageV1Api, custom: sdk.CustomObjectsApi };
    const allowed = new Set(['storage/listStorageClass', 'apps/createNamespacedDeployment', 'apps/deleteNamespacedDeployment',
        'core/createNamespacedConfigMap', 'core/createNamespacedPersistentVolumeClaim', 'core/createNamespacedSecret',
        'custom/createNamespacedCustomObject', 'custom/getNamespacedCustomObject', 'custom/deleteCollectionNamespacedCustomObject']);
    return async (plan: KubernetesRequestPlan): Promise<KubernetesRequestContext> => {
        if (!allowed.has(plan.family + '/' + plan.operation)) { return invalid(); }
        const stop = new Error('NNI request projection');
        let captured: KubernetesRequestContext | undefined;
        let calls = 0;
        const configuration = sdk.createConfiguration({ baseServer: new sdk.ServerConfiguration(origin, {}), authMethods: {}, middleware: [],
            httpApi: { send(context: KubernetesRequestContext): never { calls++; captured = context; throw stop; } } });
        const factory = new families[plan.family](configuration);
        try { await factory[plan.operation](plan.fields); }
        catch (error) { if (error === stop && calls === 1 && captured !== undefined) { return captured; } throw error; }
        return invalid();
    };
}

'''
changed=set(accepted_src)|{r['path'].removeprefix('ts/nni_manager/') for r in caller_rows if r['sha256']!=r['original_sha256']}
def change(rel,fn):
    p=safe(work,rel);before=p.read_text();after=fn(before);need(before!=after,'integration patch had no effect '+rel);p.write_text(after);changed.add(rel)
def rep(s,a,b,count=1):
    need(s.count(a)==count,'integration replacement differs '+a[:120]);return s.replace(a,b)
rel='common/httpKubernetesDeploymentBindingCandidate.ts'
def public_patch(s):
    start=s.index('type FactoryMethod =');end=s.index('// Only the selected, already-loaded KubeConfig projection')
    return (s[:start]+public_builder+s[end:]).replace('// Internal SDK 2.0.2 request factories: never call makeApiClient or a native SDK authenticator.\n// Explicit positional contracts; no source-code parsing, arbitrary method dispatch or native HTTP.', '// Public generated API capture; no native SDK network or authentication dispatch.')
change(rel,public_patch)
# Isolate reusable environment deletion authorization from trial deletion. A
# binding can authorize exactly one child selector kind, never both or an empty map.
change('common/httpKubernetesCallsiteCandidate.ts',lambda s:rep(rep(s,'private readonly app: string, private readonly experiment: string, route?: KubernetesCrdRoute)',"private readonly app: string, private readonly experiment: string, route?: KubernetesCrdRoute,\n        private readonly selectorKind: 'trialId' | 'envId' = 'trialId')"),"!['app', 'expId', 'trialId'].includes(key)","!['app', 'expId', this.selectorKind].includes(key)"))
change('common/httpKubernetesCallsiteCandidate.ts',lambda s:rep(s,'labels.size < 2 || labels.size > 3 ||','labels.size < 2 || labels.size > 3 || (this.selectorKind === \'envId\' && labels.size !== 3) ||'))
change('common/httpKubernetesClientMigrationCandidate.ts',lambda s:rep(rep(s,'    readonly experiment: string;','    readonly experiment: string;\n    readonly selectorKind?: \'trialId\' | \'envId\';'),'b.app, b.experiment, this.route);','b.app, b.experiment, this.route, b.selectorKind);'))
# Compose actual callers through one manager-scoped gate. This is a static
# loaded-config integration draft; dynamic credential owners must be integrated
# before this source is eligible for publication. Never silently fall back.
bootstrap='''// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { createRequire } from 'node:module';
import { getLogger } from './log';
import { HttpBudgetError } from './httpOperationBudget';
import { TransportResourceGate } from './httpResourceGate';
import { createKubernetesReusableBinding, KubernetesReusableBinding } from './httpKubernetesReusableBindingCandidate';
import type { LoadedKubernetesConfig } from './httpKubernetesDeploymentBindingCandidate';

const gate = new TransportResourceGate();
const sdkRequire = createRequire(__filename);

export function createManagerKubernetesBinding(experiment: string, selectorKind: 'trialId' | 'envId'): KubernetesReusableBinding {
    const { KubeConfig } = sdkRequire('@kubernetes/client-node') as { KubeConfig: new () => LoadedKubernetesConfig & { loadFromDefault(): void } };
    const config = new KubeConfig();
    config.loadFromDefault();
    const cluster = config.getCurrentCluster(), user = config.getCurrentUser();
    // Fail closed until dynamic credential and file ownership integration is complete.
    if (!cluster || !user || user.exec != null || user.authProvider != null || cluster.caFile != null || user.certFile != null || user.keyFile != null) {
        throw new HttpBudgetError('invalid');
    }
    const logger = getLogger('KubernetesTransport');
    const deployment = createKubernetesReusableBinding(config, { gate, app: 'nni-kubernetes-trial', experiment,
        environment: { ...process.env }, allowInsecureApi: cluster.skipTLSVerify === true, operationTimeoutMs: 120000,
        responseBytes: 32 * 1024 * 1024, teardownMs: 10000, warn: message => logger.warning(message) });
    return Object.freeze({ ...deployment, binding: Object.freeze({ ...deployment.binding, selectorKind }) });
}
'''
rel='common/httpKubernetesManagerBinding.ts';need(absent(work/rel),'manager binding already exists');(work/rel).write_text(bootstrap);changed.add(rel)
# Router/factory composition: allocate only for the selected Kubernetes service,
# close a newly constructed binding if the actual service constructor throws.
change('training_service/reusable/routerTrainingService.ts',lambda s:rep(rep(rep(s,"import { delay } from 'common/utils';","import { delay } from 'common/utils';\nimport { getExperimentId } from 'common/experimentStartupInfo';\nimport { createManagerKubernetesBinding } from 'common/httpKubernetesManagerBinding';"),'instance.internalTrainingService = new KubeflowTrainingService();',"const binding = createManagerKubernetesBinding(getExperimentId(), 'trialId');\n            try { instance.internalTrainingService = new KubeflowTrainingService(binding); } catch (error) { binding.close(); throw error; }"),'instance.internalTrainingService = new FrameworkControllerTrainingService();',"const binding = createManagerKubernetesBinding(getExperimentId(), 'trialId');\n            try { instance.internalTrainingService = new FrameworkControllerTrainingService(binding); } catch (error) { binding.close(); throw error; }"))
change('training_service/reusable/environments/environmentServiceFactory.ts',lambda s:rep(rep(rep(s,'export async function createEnvironmentService',"import { createManagerKubernetesBinding } from 'common/httpKubernetesManagerBinding';\n\nexport async function createEnvironmentService"),"case 'kubeflow':\n            return new KubeflowEnvironmentService(configAsAny, info);","case 'kubeflow': {\n            const binding = createManagerKubernetesBinding(info.experimentId, 'envId');\n            try { return new KubeflowEnvironmentService(configAsAny, info, binding); } catch (error) { binding.close(); throw error; }\n        }"),"case 'frameworkcontroller':\n            return new FrameworkControllerEnvironmentService(configAsAny, info);","case 'frameworkcontroller': {\n            const binding = createManagerKubernetesBinding(info.experimentId, 'envId');\n            try { return new FrameworkControllerEnvironmentService(configAsAny, info, binding); } catch (error) { binding.close(); throw error; }\n        }"))
base='training_service/reusable/environments/kubernetes/'
change(base+'kubernetesEnvironmentService.ts',lambda s:rep(rep(rep(s,"import path from 'path';","import path from 'path';\nimport type { KubernetesReusableBinding } from 'common/httpKubernetesReusableBindingCandidate';"),'constructor(_config: any, info: ExperimentStartupInfo) {','constructor(_config: any, info: ExperimentStartupInfo, protected readonly deployment: KubernetesReusableBinding) {'),'this.genericK8sClient = new GeneralK8sClient();',"if (deployment.binding.app !== this.NNI_KUBERNETES_TRIAL_LABEL || deployment.binding.experiment !== info.experimentId || deployment.binding.selectorKind !== 'envId' || deployment.snapshot().closed) {\n            throw new Error('Invalid Kubernetes environment binding');\n        }\n        this.genericK8sClient = new GeneralK8sClient(deployment.binding);\n        this.genericK8sClient.setNamespace = _config.namespace ?? deployment.namespace;"))
for name,config in [('kubeflow','KubeflowConfig'),('frameworkcontroller','FrameworkControllerConfig')]:
    rel=base+name+'EnvironmentService.ts'
    def adapt(s):
        s=rep(s,"import { execCommand } from 'common/exec_command';","import { execCommand } from 'common/exec_command';\nimport type { KubernetesReusableBinding } from 'common/httpKubernetesReusableBindingCandidate';")
        s=rep(s,'constructor(config: '+config+', info: ExperimentStartupInfo) {\n        super(config, info);','constructor(config: '+config+', info: ExperimentStartupInfo, deployment: KubernetesReusableBinding) {\n        super(config, info, deployment);')
        if name=='kubeflow':s=rep(s,'this.config.operator, this.config.apiVersion);','this.config.operator, this.config.apiVersion, this.deployment.binding);')
        else:s=rep(s,'FrameworkControllerClientFactory.createClient(this.config.namespace);','FrameworkControllerClientFactory.createClient(this.config.namespace ?? deployment.namespace, this.deployment.binding);')
        s=s.replace('this.config.namespace ?? "default"','this.config.namespace ?? deployment.namespace')
        # Do not publish a workload after an unsuccessful storage upload.
        s=rep(s,'        environment.trackingUrl = trialJobOutputUrl;',"        if (!trialJobOutputUrl) { throw new Error('Environment upload failed'); }\n        environment.trackingUrl = trialJobOutputUrl;")
        return s
    change(rel,adapt)
# Await all reusable poll operations, preserve terminal states, and reject malformed
# status without dereferencing an untrusted JSON object.
status_helper="""// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

type JobStatus = 'WAITING' | 'RUNNING' | 'FAILED' | 'SUCCEEDED';
function record(value: unknown): Record<string, unknown> | undefined {
    return value !== null && typeof value === 'object' && !Array.isArray(value) ? value as Record<string, unknown> : undefined;
}
export function readKubernetesEnvironmentStatus(job: unknown, framework: boolean): JobStatus | undefined {
    const root = record(job);
    if (!root) { throw new Error('Invalid Kubernetes job response'); }
    if (root['status'] === undefined) { return undefined; }
    const status = record(root['status']);
    if (!status) { throw new Error('Invalid Kubernetes job status'); }
    if (framework) {
        switch (status['state']) {
            case 'AttemptCreationPending': case 'AttemptCreationRequested': case 'AttemptPreparing': return 'WAITING';
            case 'AttemptRunning': return 'RUNNING';
            case 'Completed': {
                const completion = record(record(record(status['attemptStatus'])?.['completionStatus'])?.['type']);
                if (completion?.['name'] === 'Succeeded') { return 'SUCCEEDED'; }
                if (completion?.['name'] === 'Failed') { return 'FAILED'; }
                throw new Error('Invalid FrameworkController completion status');
            }
            default: return undefined;
        }
    }
    if (status['conditions'] === undefined) { return undefined; }
    if (!Array.isArray(status['conditions'])) { throw new Error('Invalid Kubernetes job conditions'); }
    const conditions = status['conditions'] as unknown[];
    if (conditions.length === 0) { return undefined; }
    const latest = record(conditions[conditions.length - 1]);
    if (!latest || typeof latest['type'] !== 'string') { throw new Error('Invalid Kubernetes job condition'); }
    switch (latest['type']) {
        case 'Created': return 'WAITING';
        case 'Running': return 'RUNNING';
        case 'Failed': return 'FAILED';
        case 'Succeeded': return 'SUCCEEDED';
        default: return undefined;
    }
}
"""
rel='common/httpKubernetesEnvironmentStatus.ts';need(absent(work/rel),'status helper already exists');(work/rel).write_text(status_helper);changed.add(rel)
for name,framework in [('kubernetes',False),('frameworkcontroller',True)]:
    rel=base+name+'EnvironmentService.ts'
    def adapt_poll(s):
        start=s.index('    public async refreshEnvironmentsStatus(environments: EnvironmentInformation[]): Promise<void> {')
        end=s.index('\n    }',start)+len('\n    }')
        method="""    public async refreshEnvironmentsStatus(environments: EnvironmentInformation[]): Promise<void> {
        const client = this.kubernetesCRDClient;
        if (!client) { throw new Error('Kubernetes CRD client not initialized'); }
        const pending = environments.filter(environment => !['SUCCEEDED', 'FAILED', 'USER_CANCELED'].includes(environment.status));
        const outcomes = await Promise.allSettled(pending.map(async environment => {
            const name = ('nniexp' + this.experimentId + 'env' + environment.id).toLowerCase();
            const status = readKubernetesEnvironmentStatus(await client.getKubernetesJob(name), FRAMEWORK);
            if (status !== undefined && !['SUCCEEDED', 'FAILED', 'USER_CANCELED'].includes(environment.status)) {
                environment.setStatus(status);
            }
        }));
        if (outcomes.some(outcome => outcome.status === 'rejected')) { throw new Error('Kubernetes environment status collection failed'); }
    }""".replace('FRAMEWORK','true' if framework else 'false')
        s=s[:start]+method+s[end:]
        if framework:s=s.replace('import { FrameworkControllerJobStatus, FrameworkControllerTrialConfigTemplate,\n     FrameworkControllerJobCompleteStatus }', 'import { FrameworkControllerTrialConfigTemplate }')
        else:s=s.replace("import { KubeflowJobStatus } from 'training_service/kubernetes/kubeflow/kubeflowConfig';\n",'')
        return rep(s,"import { execCommand } from 'common/exec_command';","import { execCommand } from 'common/exec_command';\nimport { readKubernetesEnvironmentStatus } from 'common/httpKubernetesEnvironmentStatus';")
    change(rel,adapt_poll)
# Explicit reusable lifecycle closure through the real dispatcher; all existing
# non-Kubernetes services keep their existing behavior through the default method.
change('training_service/reusable/environment.ts',lambda s:rep(s,'export abstract class EnvironmentService {','export abstract class EnvironmentService {\n\n    public closeTransport(): void { return; }'))
change(base+'kubernetesEnvironmentService.ts',lambda s:rep(s,'    public get environmentMaintenceLoopInterval(): number {','    public override closeTransport(): void { this.deployment.close(); }\n\n    public get environmentMaintenceLoopInterval(): number {'))
change('training_service/reusable/trialDispatcher.ts',lambda s:rep(s,'    public async cleanUp(): Promise<void> {\n        if (this.commandEmitter',"    public async cleanUp(): Promise<void> {\n        try { await this.cleanUpOwned(); } finally {\n            for (const service of this.environmentServiceList) { service.closeTransport(); }\n        }\n    }\n\n    private async cleanUpOwned(): Promise<void> {\n        if (this.commandEmitter"))
# Capture complete source receipts before running the build; include source
# bytes for every candidate path, not machine-local files or node_modules.
rows=[]
for rel in sorted(changed):
    raw=safe(work,rel).read_bytes();archive='integrated-'+rel.replace('/','--');need(absent(run/archive),'duplicate integrated archive path');(run/archive).write_bytes(raw)
    rows.append({'path':'ts/nni_manager/'+rel,'previous_git_blob':tracked.get(rel),'archive':archive,'bytes':len(raw),'sha256':sha(raw),'git_blob':hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest()})
write('integrated-source-identities.json',rows)
# Fail fast on exact new helper/transport lint and compile; no disabled rules.
# The production full tree compile is intentionally recorded separately because
# Azure and REST migration are still outstanding, and any other errors must be fixed.
print('Integrated actual manager source tree assembled; starting strict build screen',flush=True)
command('integrated-transport-lint',compile_args('route-entry-lint'),120)
shutil.rmtree(checked(work,'emitted'))
command('integrated-transport-compile',compile_args('route-entry-compile'),180)
# Replay the actual affected legacy caller wire proof against the new public
# request-capture implementation. Keep the archived accepted caller source bytes
# and original validator exactly; the changed transport is genuinely executed.
raw=safe(submission_root,'sdk-caller-probe.mjs').read_bytes();need(sha(raw)==submission_entries['sdk-caller-probe.mjs'],'submission probe differs');(run/'sdk-caller-probe.mjs').write_bytes(raw)
for row in caller_rows:
    (run/row['archive']).write_bytes(safe(submission_root,row['archive']).read_bytes())
write('caller-source-identities.json',caller_rows)
command('sdk-caller-syntax',[node,'--check',run/'sdk-caller-probe.mjs'],30)
stdout=command('sdk-caller-tests',[node,run/'sdk-caller-probe.mjs',run/'sdk-caller-events.jsonl'],600,True)
report=json.loads(stdout);write('sdk-caller-observations.json',report)
sc={**globals(),'run':run};exec(compile_nodes([next(n for n in submission_ast.body if isinstance(n,ast.FunctionDef) and n.name=='qualify_callers')]),sc)
repeated=sc['qualify_callers'](report,[json.loads(l) for l in (run/'sdk-caller-events.jsonl').read_bytes().splitlines()]);need(repeated['qualified']==162,'integrated caller regressions differ');write('sdk-caller-summary.json',repeated)
# Full exact manager tsconfig; diagnostics are NOT suppressed, and a nonzero
# result is never credited as acceptance. Record all errors in one pass.
full_ok=False
try:
    command('full-manager-typecheck',[node,work/'node_modules/typescript/bin/tsc','--project',work/'tsconfig.json','--noEmit','--incremental','false','--pretty','false'],300)
    full_ok=True
except RuntimeError as error:
    need(str(error)=='candidate command failed full-manager-typecheck' and newreceipts[-1]['exit']==2,'unexpected full compile failure: '+str(error))
    network=load(safe(run,'full-manager-typecheck-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'full compile namespace differs')
    need(not ns['temp_inventory'](tmp),'full compile temp changed')
write('full-manager-build-status.json',{'exit':0 if full_ok else newreceipts[-1]['exit'],'qualified':full_ok,'status':'PASS' if full_ok else 'BLOCKED_UNRESOLVED_DIAGNOSTICS','production_migration_complete':False})
# Complete all historical preservation gates even when the full-manager build
# identifies pending integration errors. No reuse is counted as a fresh test.
new_tree=inventory(work,'stage_inventory');write('integrated-inventory-before.json',new_tree)
physical_all('before');historical('before');physical_all('after');historical('after')
need(inventory(work,'stage_inventory')==new_tree,'integrated candidate changed during preservation');write('integrated-inventory-after.json',new_tree)
failed_deployment_scratch('after');failed_reusable_scratch('after');failed_reusable_r2_scratch('after');verify_original('after');submission_preserve('after');write('repository-recovery-after.json',state_check());ns['toolchain']()
need(digest(Path('/usr/bin/openssl'))==load(safe(old,'openssl-identity.json'))['sha256'],'OpenSSL changed')
aftermem=memory('after');need(aftermem['vmstat']==mem['vmstat'],'OOM kill counter changed during validation')
write('summary.json',{'status':'INCOMPLETE_PRODUCTION_INTEGRATION_NOT_ACCEPTED','classification':'consolidated-kubernetes-milestone-integration-build','candidate_sources':rows,'full_manager_compile':full_ok,'repeated_caller':repeated,'new_runtime_outcomes':0,'accepted_submission_manifest':SUBMISSION_MAN,'limits':['Public SDK capture, scoped reusable selector and actual caller composition candidate; static loaded config only. File/in-cluster/exec/OIDC ownership, retry attachment, real reusable wire tests, actual manifest and run-loop lifecycle, full build/lint, Azure and REST migration remain mandatory. No production publication.']})
print('Kubernetes integration candidate evidence collected; milestone remains OPEN',flush=True)
