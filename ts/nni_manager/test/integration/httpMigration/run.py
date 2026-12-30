# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.
# Explicit loopback integration suite. Run after the manager build in a network-isolated test environment.
import hashlib,json,os,re,subprocess,sys
from pathlib import Path
probes=Path(__file__).resolve().parent
work=probes.parents[2]
assert Path.cwd()==work and len(sys.argv)==3
node=Path(sys.argv[1]);run=Path(sys.argv[2]).resolve()
assert node.is_absolute() and node.is_file() and run.is_dir() and not run.is_relative_to(work)
route_names=('direct','http-connect','https-connect','scoped-direct','scoped-http-connect','scoped-https-connect')
sdk_crds=[('kubeflow.org',v,p) for p in ('tfjobs','pytorchjobs') for v in ('v1alpha2','v1beta1','v1beta2','v1')]+[('frameworkcontroller.microsoft.com','v1','frameworks')]
def need(ok,msg):
    if not ok:raise RuntimeError(msg)
def sha(b):return hashlib.sha256(b).hexdigest()
def digest(p):return sha(p.read_bytes())
def write(name,value):
    with (run/name).open('x') as f:json.dump(value,f,indent=2,sort_keys=True);f.write('\n')
def command(name,args,timeout,active=False):
    with (run/(name+'.stdout')).open('xb') as o,(run/(name+'.stderr')).open('xb') as e:
        code=subprocess.run(list(map(str,args)),cwd=work,stdout=o,stderr=e,timeout=timeout).returncode
    write(name+'-exit.json',{'exit':code,'stdout_sha256':digest(run/(name+'.stdout')),'stderr_sha256':digest(run/(name+'.stderr'))})
    need(code==0,'probe process failed '+name)
    return (run/(name+'.stdout')).read_bytes()

def migration_azure():
    command('azure-migration-syntax',[node,'--check',probes/'azure-migration-probe.cjs'],30)
    raw=command('azure-migration-tests',[node,probes/'azure-migration-probe.cjs'],900,True)
    need(not (run/'azure-migration-tests.stderr').read_bytes() and not any(x in raw for x in (b'SharedKey ',b'fixture-password',b'BwcHBwcHBwcH')),'Azure probe stderr or credential leakage')
    report=json.loads(raw);write('azure-migration-observations.json',report)
    routes=['direct','http-connect','https-connect'];modes=['roundtrip','restart','changed-restart','changed-header','missing-tag','wrong-range','mutation-503','redirect','cancel','path-rejection','cleanup-complete','cleanup-primary']
    need(report['status']=='COLLECTED_NOT_ACCEPTED' and not report['failures'] and [(r['route'],r['mode']) for r in report['rows']]==[(r,m) for r in routes for m in modes],'Azure case coverage incomplete')
    need(report['keyControls']==['argv-success','nonzero','bounded-output','argument-rejection'],'Azure subprocess controls differ')
    large=(bytes(range(251))*((4*1024*1024+193)//251+1))[:4*1024*1024+193]
    small='fixture-binary\x00\xff'.encode();old=b'old destination';empty_gate={'waiting':0,'reserved':{'exchanges':0,'azureBytes':0,'kubeRequestBytes':0,'kubeResponseBytes':0}}
    origins=connects=peers=0
    for row in report['rows']:
        mode=row['mode'];ev=row['events'];gets=[e for e in ev if e['method']=='GET' and e['comp']!='list'];cleanup=mode.startswith('cleanup-');expected_gate={'waiting':0,'reserved':{'exchanges':1,'azureBytes':16777216,'kubeRequestBytes':0,'kubeResponseBytes':0}} if cleanup else empty_gate;need(row['qualified'] is True and row['gate']==expected_gate and row['peers']==0 and row['opens']==row['closes']>=len(ev) and row['connects']==(0 if row['route']=='direct' else len(ev)),'Azure lease/socket reconciliation differs')
        need(all(type(e['bytes']) is int and 0<=e['bytes']<=4*1024*1024 and re.fullmatch('[0-9a-f]{64}',e['bodyHash']) for e in ev),'Azure wire body bound differs')
        need(row['destinationHash']==sha(large if mode=='roundtrip' else small if mode=='restart' else old),'Azure destination identity differs')
        if cleanup:
            need(row['cleanup']=={'kind':'cleanup','primary':'transient' if mode=='cleanup-primary' else None,'calls':1,'injected':1} and len(ev)==1 and not gets,'failed Azure teardown classification/dispatch differs')
            need((ev[0]['method'],ev[0]['status'],ev[0]['comp'],ev[0]['restype'])==(('GET',503,'list','directory') if mode=='cleanup-primary' else ('PUT',201,None,'share')),'failed Azure teardown wire projection differs')
        elif mode=='roundtrip':
            put=[e for e in ev if e['comp']=='range'];want=[('/folder/large.bin','bytes=0-4194303',4194304,sha(large[:4194304])),('/folder/large.bin','bytes=4194304-4194496',193,sha(large[4194304:])),('/folder/nested/small.bin','bytes=0-'+str(len(small)-1),len(small),sha(small))]
            need(sorted((e['path'],e['range'],e['bytes'],e['bodyHash']) for e in put)==sorted(want) and all(e['status']==201 for e in put),'Azure exact range upload differs')
            need([e['status'] for e in ev if e['restype']=='share']==[201,409] and len([e for e in ev if e['comp']=='list'])==4 and len([e for e in ev if e['method']=='HEAD'])==6 and len(gets)==2,'Azure creation/pagination/download projections differ')
        elif mode=='mutation-503':need(len(ev)==1 and ev[0]['method']=='PUT' and ev[0]['status']==503 and not gets,'unsafe mutation replay')
        elif mode=='path-rejection':need(len(ev)==1 and ev[0]['comp']=='list' and not gets,'path rejection dispatched unexpectedly')
        else:
            need(len(gets)==(2 if mode=='restart' else 1) and all(e['range']=='bytes=0-'+str(len(small)-1) for e in gets),'Azure native resume or additional dispatch differs')
            need([e['method'] for e in ev]==(['GET','HEAD','GET','HEAD','GET','HEAD'] if mode=='restart' else ['GET','HEAD','GET','HEAD'] if mode=='changed-restart' else ['GET','HEAD','GET']),'Azure fault ownership/identity request order differs')
        origins+=len(ev);connects+=row['connects'];peers+=row['opens']
    need(all(r['cleanup'] is None for r in report['rows'] if not r['mode'].startswith('cleanup-')) and origins==156 and connects==104 and peers==364,'Azure cleanup or wire totals differ')
    result={'qualified':36,'cleanup_controls':6,'key_controls':4,'origins':origins,'connects':connects,'peer_pairs':peers,'probe_sha256':digest(probes/'azure-migration-probe.cjs')};write('azure-migration-summary.json',result);return result

def migration_provisioning():
    command('migration-provisioning-syntax',[node,'--check',probes/'provisioning-probe.cjs'],30)
    raw=command('migration-provisioning-tests',[node,probes/'provisioning-probe.cjs'],60)
    need(not (run/'migration-provisioning-tests.stderr').read_bytes() and b'BwcHBwcHBwcH' not in raw,'provisioning stderr or credential leakage')
    report=json.loads(raw);write('migration-provisioning-observations.json',report)
    modes=['key-failure','share-failure','secret-failure','success','upload-success','upload-failure']
    need(report['status']=='COLLECTED_NOT_ACCEPTED' and [(r['family'],r['mode']) for r in report['rows']]==[(f,m) for f in ('traditional','reusable') for m in modes],'provisioning cases differ')
    for r in report['rows']:
        m=r['mode'];ev=['key'] if m=='key-failure' else ['key','client','share'] if m=='share-failure' else ['key','client','share','secret']
        if m.startswith('upload-'):ev.append('upload')
        need(r['events']==ev and r['qualified'] is True and r['published']==(m not in modes[:3]) and r['uri']==('https://fixtureaccount.file.core.windows.net/fixture-share/folder' if m=='upload-success' else '' if m=='upload-failure' else None),'provisioning ownership/order differs')
    return {'qualified':12,'scope':'actual compiled callers with substituted host boundaries'}

def qualify_integration(report):
    labels=['default-config','merged-relative-token-ca','incluster-precedence','token-ambiguity','unsupported-exec','unsupported-oidc','unsupported-basic','missing-token-file','invalid-inline-token','plaintext-rejected','duplicate-selected-name','duplicate-yaml-key','kubeflow-empty-condition','kubeflow-running','framework-complete','framework-malformed']
    need(report['status']=='COLLECTED_NOT_ACCEPTED' and report['local']==labels,'integrated configuration/local coverage differs')
    routes=['direct','http-connect','https-connect','scoped-direct','scoped-http-connect','scoped-https-connect']
    need([r['route'] for r in report['wire']]==routes,'integrated route coverage differs')
    storage='/apis/storage.k8s.io/v1/storageclasses'
    expected=[{'method':'GET','path':storage,'query':{},'status':s,'bytes':0} for s in (503,200,403)]
    for g,v,p in sdk_crds:
        expected.append({'method':'DELETE','path':'/apis/'+g+'/'+v+'/namespaces/fixture-ns/'+p,'query':{'labelSelector':'app=nni-kubernetes-trial,expId=fixture-exp,envId=one','propagationPolicy':'Background'},'status':200,'bytes':0})
    need(len(expected)==12,'integrated expected path coverage differs')
    for row in report['wire']:
        route=row['route'];proxied=not route.endswith('direct');scoped=route.startswith('scoped-')
        need(row['events']==expected and row['connects']==(12 if proxied else 0),'integrated wire sequence differs '+route)
        need(row['owners']==12 and row['opens']==row['closes'] and row['opens']>0 and row['peers']==0 and row['closed'] is True,'integrated ownership differs '+route)
        need(row['gate']=={'waiting':0,'reserved':{'exchanges':0,'azureBytes':0,'kubeRequestBytes':0,'kubeResponseBytes':0}},'integrated final gate differs '+route)
        need((row['warnings']>0 if scoped else row['warnings']==0),'integrated scoped warning differs '+route)
    return {'local':len(labels),'wire_routes':len(routes),'origins':sum(len(r['events']) for r in report['wire']),'connects':sum(r['connects'] for r in report['wire']),'peer_pairs':sum(r['opens'] for r in report['wire'])}

def qualify_provider(report):
    labels=['basic-missing-password','basic-colon','basic-control','basic-token','exec-token','exec-basic','exec-interactive','exec-env-override','oidc-still-explicitly-blocked','exec-nonzero','exec-malformed','exec-missing','exec-expired','exec-wrong-version','exec-certificate','exec-duplicate','exec-stdout-cap','exec-stderr-cap','exec-command-notfound','exec-v1beta1','exec-deadline','exec-cancelled-waiter','exec-single-flight','exec-proactive-expiry']
    need(report['status']=='COLLECTED_NOT_ACCEPTED' and report['local']==labels,'provider local coverage differs')
    need([(r['route'],r['mode']) for r in report['wire']]==[(route,mode) for route in route_names for mode in ('basic','exec')],'provider wire coverage differs')
    storage='/apis/storage.k8s.io/v1/storageclasses';post='/api/v1/namespaces/fixture-ns/configmaps';delete='/apis/apps/v1/namespaces/fixture-ns/deployments/one'
    expected_basic=[('GET',storage,503,0),('GET',storage,200,0),('GET',storage,401,0),('POST',post,201,0),('DELETE',delete,401,0),('DELETE',delete,200,0)]
    expected_exec=[('GET',storage,200,1),('GET',storage,200,1),('GET',storage,401,1),('GET',storage,200,2),('GET',storage,401,2),('GET',storage,401,3),('GET',storage,403,3),('POST',post,401,3),('DELETE',delete,401,3),('DELETE',delete,200,3),('GET',storage,401,3)]
    empty={'waiting':0,'reserved':{'exchanges':0,'azureBytes':0,'kubeRequestBytes':0,'kubeResponseBytes':0}}
    origins=connects=peers=0
    for row in report['wire']:
        route,mode=row['route'],row['mode'];expected=expected_basic if mode=='basic' else expected_exec;proxied=not route.endswith('direct');scoped=route.startswith('scoped-')
        need([(e['method'],e['url'],e['status'],e['generation']) for e in row['events']]==expected,'provider origin sequence differs '+route+' '+mode)
        need(all((e['bytes']>0 if e['method']=='POST' else e['bytes']==0) for e in row['events']),'provider body ownership differs')
        need(row['helperCalls']==(0 if mode=='basic' else 5) and row['owners']==len(expected) and row['peers']==0 and row['opens']==row['closes'] and row['opens']>=len(expected),'provider lifecycle differs')
        need(row['connects']==(len(expected) if proxied else 0) and row['gate']==empty and row['binding']=={'closed':True,'active':0} and (row['warnings']>0 if scoped else row['warnings']==0),'provider closure or trust scope differs')
        origins+=len(expected);connects+=row['connects'];peers+=row['opens']
    need(origins==102 and connects==68,'provider wire totals differ')
    return {'local':len(labels),'wire_scenarios':12,'origins':origins,'connects':connects,'peer_pairs':peers,'probe_sha256':digest(probes/'provider-probe.mjs')}

def qualify_oidc_integrated(report):
    need(report['status']=='COLLECTED_NOT_ACCEPTED' and report['local']==['ambiguous-token','missing-id-token','untrusted-plain-origin'],'OIDC local controls differ')
    need([r['route'] for r in report['wire']]==list(route_names),'OIDC route coverage differs')
    storage='/apis/storage.k8s.io/v1/storageclasses';post='/api/v1/namespaces/fixture-ns/configmaps';delete='/apis/apps/v1/namespaces/fixture-ns/deployments/one'
    expected=[('GET',storage,200,1),('GET',storage,200,1),('GET',storage,401,1),('GET',storage,200,2),('GET',storage,401,2),('GET',storage,401,3),('GET',storage,401,3),('GET',storage,200,4),('GET',storage,403,4),('POST',post,401,4),('DELETE',delete,401,4),('DELETE',delete,200,4)]
    issuer_expected=['discovery','jwks']+['discovery','token','jwks']*3
    empty={'waiting':0,'reserved':{'exchanges':0,'azureBytes':0,'kubeRequestBytes':0,'kubeResponseBytes':0}}
    origins=connects=peers=issuer_requests=0
    for row in report['wire']:
        route=row['route'];proxied=not route.endswith('direct');scoped=route.startswith('scoped-')
        need([(e['method'],e['url'],e['status'],e['generation']) for e in row['events']]==expected,'OIDC API sequence differs '+route)
        need(all((e['bytes']>0 if e['method']=='POST' else e['bytes']==0) for e in row['events']),'OIDC API body ownership differs')
        need(row['identity']==issuer_expected and row['refreshes']==3 and row['owners']==12,'OIDC identity sequence differs '+route)
        need(row['connects']==(12 if proxied else 0) and row['opens']==row['closes'] and row['opens']>0 and row['peers']==0,'OIDC socket ownership differs '+route)
        need(row['gate']==empty and row['binding']=={'closed':True,'active':0} and (row['warnings']>0 if scoped else row['warnings']==0) and row['waiterCancellation'] is True and row['configUnchanged'] is True,'OIDC resource/config ownership differs '+route)
        origins+=len(row['events']);connects+=row['connects'];peers+=row['opens'];issuer_requests+=len(row['identity'])
    faults=[('wrong-issuer',['discovery']),('forbidden-endpoint',['discovery']),('redirect',['discovery']),('duplicate-key',['discovery','jwks']),('bad-signature',['discovery','jwks']),('wrong-audience',['discovery','jwks']),('untrusted-issuer',[]),('expired-bootstrap',['discovery','jwks','token','jwks']),('public-client',['discovery','jwks','token','jwks']),('wrong-subject',['discovery','jwks','token','jwks'])]
    need([(r['label'],r['identity']) for r in report['faults']]==faults and all(r['api']==0 and r['peers']==0 and r['gate']==empty for r in report['faults']),'OIDC fault coverage differs')
    need(origins==72 and connects==48 and issuer_requests==66,'OIDC wire totals differ')
    return {'local':len(report['local']),'wire_routes':len(report['wire']),'fault_and_bootstrap_controls':len(faults),'origins':origins,'connects':connects,'issuer_requests':issuer_requests+sum(len(e) for _,e in faults),'wire_peer_pairs':peers,'probe_sha256':digest(probes/'oidc-integrated-probe.mjs')}

def qualify_oidc_compat(report):
    need(report['local']==['ambiguous-token','missing-id-token','untrusted-plain-origin','invalid-auth-method','invalid-issuer-proxy'],'OIDC compatibility local coverage differs')
    need([r['label'] for r in report['faults']]==['wrong-issuer','forbidden-endpoint','redirect','duplicate-key','bad-signature','wrong-audience','untrusted-issuer','unsupported-method','expired-bootstrap','public-client','wrong-subject','proxy-denied','untrusted-proxy'],'OIDC compatibility faults differ')
    empty={'waiting':0,'reserved':{'exchanges':0,'azureBytes':0,'kubeRequestBytes':0,'kubeResponseBytes':0}}
    extra={'unsupported-method':['discovery'],'proxy-denied':[],'untrusted-proxy':[]}
    for r in report['faults']:
        if r['label'] in extra:
            need(r['identity']==extra[r['label']] and r['api']==0 and r['peers']==0 and r['gate']==empty and r.get('issuerConnects',0)==int(r['label']=='proxy-denied'),'OIDC compatibility fault differs '+r['label'])
    for row in report['wire']:
        need(row['issuerConnects']==(0 if row['route'].endswith('direct') else 11),'OIDC issuer CONNECT coverage differs '+row['route'])
    base={**report,'local':report['local'][:3],'faults':[r for r in report['faults'] if r['label'] not in extra]}
    result=qualify_oidc_integrated(base)
    need(sum(r['issuerConnects'] for r in report['wire'])==44,'OIDC compatibility issuer CONNECT total differs')
    return {**result,'local':5,'fault_and_bootstrap_controls':13,'issuer_requests':88,'issuer_connects':45,'probe_sha256':digest(probes/'oidc-compat-probe.mjs')}

def kube(name,qualify):
    file=probes/(name+'-probe.mjs')
    command(name+'-syntax',[node,'--check',file],30)
    raw=command(name+'-tests',[node,file],420,True)
    need(not (run/(name+'-tests.stderr')).read_bytes() and not any(x in raw for x in (b'fixture-raw-token',b'fixture-exec-',b'fixture-basic-pass',b'fixture-refresh-',b'fixture-oidc-secret',b'synthetic-secret',b'fixture-access',b'fixture-proxy-secret')),'credential leakage or stderr '+name)
    report=json.loads(raw);write(name+'-observations.json',report)
    return qualify(report)
results={}
for name,fn in [('azure',migration_azure),('provisioning',migration_provisioning),('configuration',lambda:kube('integration',qualify_integration)),('basic-exec',lambda:kube('provider',qualify_provider)),('oidc',lambda:kube('oidc-integrated',qualify_oidc_integrated)),('oidc-compatibility',lambda:kube('oidc-compat',qualify_oidc_compat))]:
    try:results[name]={'status':'PASS','result':fn()}
    except (RuntimeError,AssertionError,ValueError,KeyError,subprocess.SubprocessError) as error:results[name]={'status':'BLOCKED','reason':str(error)[:500]}
    print(name,results[name]['status'],flush=True)
write('integration-results.json',results)
sys.exit(0 if all(x['status']=='PASS' for x in results.values()) else 1)
