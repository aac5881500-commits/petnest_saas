const test=require('node:test');const assert=require('node:assert/strict');const {createRequire}=require('node:module');
const req=createRequire(__filename);
const p=req('./security_monitor_policy');
const {observeSession,recordSecurityEvent}=req('./security_monitor_events');
const {overview,readIdentityActivity,googleApi}=req('./security_monitor');
const NOW=Date.parse('2026-12-08T12:00:00Z');
const event=(kind='sign_in_failure',id='1',at=NOW,extras={})=>p.safeEvent({id,kind,at,ip:'192.0.2.1',accountKey:'a',...extras});
test('read permission uses verified UID and enabled platform log permission',()=>{
 assert.equal(p.canReadSecurity(p.ROOT,null),true);
 for(const user of [null,{uid:p.ROOT},{role:'owner',enabled:true},{role:'super_admin',enabled:false},{enabled:true,permissions:{view_platform_logs:true}}])assert.equal(!!p.canReadSecurity('stranger',user),false);
 assert.equal(p.canReadSecurity('admin',{enabled:true,permissions:['view_platform_logs']}),true);
 assert.equal(p.canReadSecurity('super',{enabled:true,role:'super_admin'}),true);
});
test('client platform is unverified; forged forwarding headers are ignored',()=>{
 assert.deepEqual(p.sourceOf({data:{clientPlatform:'web'},rawRequest:{ip:'192.0.2.1',headers:{'x-forwarded-for':'8.8.8.8'}}}),{
  ip:'192.0.2.1',platform:'web',sourceVerified:false,userAgent:''});
 assert.equal(p.sourceOf({app:{appId:'1:38879325834:web:ae2e59521bfcb9cbd40773'},data:{clientPlatform:'ios'}}).platform,'web');
 assert.equal(p.sourceOf({app:{appId:'unregistered'}}).sourceVerified,false);
 assert.equal(p.sourceOf({rawRequest:{ip:'not-an-ip'}}).ip,'');
});
test('Auth activity parser sanitizes secrets and distinguishes unknown outcomes',()=>{
 const input={timestamp:new Date(NOW).toISOString(),insertId:'provider1',jsonPayload:{
  methodName:'google.cloud.identitytoolkit.v1.AuthenticationService.SignInWithPassword',
  request:{email:'owner@example.com',password:'SECRET_PASSWORD',idToken:'SECRET_TOKEN'},
  status:{code:7},response:{refreshToken:'SECRET_REFRESH'},requestMetadata:{callerIp:'192.0.2.1'}}};
 const parsed=p.identityEvent(input);assert.equal(parsed.kind,'sign_in_failure');
 assert.equal(parsed.accountLabel,'o***@example.com');assert.equal(parsed.ip,'192.0.2.1');
 assert(!JSON.stringify(parsed).includes('SECRET'));assert(!JSON.stringify(parsed).includes('owner@example.com'));
 input.jsonPayload.status={code:0};assert.equal(p.identityEvent(input).kind,'sign_in_success');
 delete input.jsonPayload.status;assert.equal(p.identityEvent(input).kind,'sign_in_unknown');
 input.timestamp='bad';assert.equal(p.identityEvent(input),null);
});
test('unknown event types and malformed timestamps are rejected',()=>{
 assert.equal(p.safeEvent({kind:'fake_admin_login',at:NOW}),null);
 assert.equal(p.safeEvent({kind:'sign_in_failure',at:Infinity}),null);
});
test('ten failures inside five minutes raise one IP alert and duplicate logs do not inflate it',()=>{
 const events=Array.from({length:10},(_,i)=>event('sign_in_failure',String(i),NOW+i*1000));
 const result=p.summarize([...events,...events]);assert.equal(result.counts.signInFailures,10);
 assert.equal(result.alerts.filter(a=>a.kind==='repeated_failures').length,1);
 assert.equal(p.summarize(events.map((e,i)=>({...e,at:NOW+i*60000}))).counts.alerts,0);
 assert.equal(p.summarize(events.map((e,i)=>({...e,ip:`192.0.2.${i+1}`}))).counts.alerts,0);
});
test('failure followed by success is correlated by account and time',()=>{
 const failures=Array.from({length:5},(_,i)=>event('sign_in_failure',String(i),NOW+i*1000));
 assert.equal(p.summarize([...failures,event('sign_in_success','ok',NOW+10000)]).alerts[0].kind,'success_after_failures');
 assert.equal(p.summarize([...failures,event('sign_in_success','other',NOW+10000,{accountKey:'b'})]).alerts.length,0);
 assert.equal(p.summarize([...failures,event('sign_in_success','late',NOW+700000)]).alerts.length,0);
});
test('sensitive audit masks bank data, preserves auth context, and ignores unrelated fields',()=>{
 const change={id:'change',time:new Date(NOW).toISOString(),authId:'service@example.com',authType:'system',params:{shopId:'A'},
  data:{before:{exists:true,data:()=>({accountNumber:'111122223333',secret:'before'})},
    after:{exists:true,ref:{path:'shops/A'},data:()=>({accountNumber:'999988887777',secret:'TOKEN'})}}};
 const result=p.auditEvent(change,'bank_settings_changed',['accountNumber']);
 assert.equal(result.actorType,'system');assert.equal(result.changes[0].before,'****3333');
 assert.equal(result.changes[0].after,'****7777');assert(!JSON.stringify(result).includes('TOKEN'));
 assert.equal(p.auditEvent(change,'bank_settings_changed',['bankName']),null);
});
test('session observer logs established sessions only and does not retain tokens/passwords',async()=>{
 const saved=[];const request={auth:{uid:'u'},data:{password:'SECRET',clientPlatform:'web'},rawRequest:{ip:'192.0.2.1'}};
 const response={status:'enrolled',customToken:'SECRET_TOKEN',lockTicket:'SECRET_TICKET'};
 assert.equal(await observeSession(async()=>response,async e=>saved.push(e),()=>NOW)(request),response);
 assert.equal(saved[0].kind,'session_established');assert(!JSON.stringify(saved).includes('SECRET'));
 await observeSession(async()=>({status:'active'}),async e=>saved.push(e),()=>NOW)(request);assert.equal(saved.length,1);
 await observeSession(async()=>response,async e=>saved.push(e),()=>NOW)({...request,data:{replace:true}});
 assert.equal(saved[1].kind,'session_replaced');
});
test('session rejection stays distinct from password failure and is bounded per minute',async()=>{
 const saved=[];const error=Object.assign(new Error('password=SECRET'),{code:'permission-denied'});
 const wrapped=observeSession(async()=>{throw error;},async e=>saved.push(e),()=>NOW);
 const request={auth:{uid:'u'},rawRequest:{ip:'192.0.2.1'}};
 for(let i=0;i<2;i++)await assert.rejects(wrapped(request),e=>e===error);
 assert.equal(saved[0].kind,'session_denied');assert.equal(saved[0].id,saved[1].id);
 assert(!JSON.stringify(saved).includes('SECRET'));
});
test('monitoring storage failure cannot break successful login',async()=>{
 const result=await observeSession(async()=>({status:'enrolled',customToken:'ok'}),async()=>{throw Object.assign(new Error('SECRET'),{code:14});})(
  {auth:{uid:'u'},data:{}});
 assert.equal(result.customToken,'ok');
});
test('event recorder is idempotent and only writes sanitized server data',async()=>{
 const writes=[];let exists=false;
 const db={collection:name=>({doc:id=>({create:async value=>{
  if(exists)throw {code:6};exists=true;writes.push({name,id,value});
 }})})};
 await recordSecurityEvent({...event(),password:'SECRET'},db);await recordSecurityEvent(event(),db);
 assert.equal(writes.length,1);assert.equal(writes[0].name,'platform_security_events');
 assert(!JSON.stringify(writes).includes('SECRET'));assert(writes[0].value.expiresAt.toMillis()>NOW);
});
test('disabled identity logging is not reported as zero observed attacks',async()=>{
 let calls=0;const source=await readIdentityActivity('test',NOW,async()=>{calls++;return {monitoring:{requestLogging:{enabled:false}}};});
 assert.equal(source.status,'disabled');assert.equal(calls,1);
 const denied=await readIdentityActivity('test',NOW,async()=>{throw {status:403};});assert.equal(denied.status,'permission_required');
});
test('provider pagination is bounded and incomplete data is marked',async()=>{
 let calls=0;
 const source=await readIdentityActivity('test',NOW,async(url,body)=>{
  calls++;return body?{entries:[],nextPageToken:'more'}:{monitoring:{requestLogging:{enabled:true}}};});
 assert.equal(calls,6);assert.equal(source.truncated,true);assert.equal(source.status,'connected');
});
function fixture(user,docs=[]) {
 let reads=0;
 const q={where(){return q;},orderBy(){return q;},limit(){return q;},async get(){reads++;return {docs};}};
 return {db:{doc:()=>({get:async()=>({data:()=>user})}),collection:()=>q},get reads(){return reads;},identity:async()=>({status:'disabled',events:[],truncated:false}),now:()=>NOW};
}
test('unauthorized or inspection requests are rejected before any event query',async()=>{
 for(const request of [{data:{}},{auth:{uid:'shopOwner',token:{}},data:{}},{auth:{uid:p.ROOT,token:{petnestInspection:true}},data:{}}]){
  const f=fixture({enabled:false});await assert.rejects(overview(request,f),e=>e.code==='permission-denied');assert.equal(f.reads,0);
 }
});
test('authorized overview validates range, caps results, exposes partial status',async()=>{
 const docs=Array.from({length:1001},(_,i)=>({id:String(i),data:()=>event('points_changed',String(i),NOW-i*1000)}));
 const f=fixture({enabled:true,permissions:['view_platform_logs']},docs);
 const request={auth:{uid:'auditor',token:{}},data:{hours:24}};
 const result=await overview(request,f);assert.equal(result.truncated,true);assert.equal(result.sampled,1000);
 assert.equal(result.events.length,200);assert.equal(result.sources.identity.status,'disabled');
 assert.equal(result.events[0].accountKey,undefined);
 await assert.rejects(overview({...request,data:{hours:'24 OR injected'}},f),e=>e.code==='invalid-argument');
});
test('Google API helper never returns credentials or raw error response',async()=>{
 let headers;
 const api=googleApi('test',{getAccessToken:async()=>({access_token:'SECRET'})},async(url,options)=>{headers=options.headers;return {ok:false,status:403};});
 await assert.rejects(api('https://example.com'),e=>e.status===403&&!e.message.includes('SECRET'));
 assert.equal(headers.Authorization,'Bearer SECRET');
});

 test('known Identity Platform RequestLog empty protobuf status means OK, absent status stays unknown',()=>{
 const row={timestamp:new Date(NOW).toISOString(),jsonPayload:{'@type':'type.googleapis.com/google.cloud.identitytoolkit.logging.RequestLog',methodName:'google.cloud.identitytoolkit.v1.AuthenticationService.SignInWithPassword',status:{},metadata:{userId:'u'}}};
 assert.equal(p.identityEvent(row).kind,'sign_in_success');
 assert.equal(p.identityEvent(row).uid,'u');delete row.jsonPayload.status;
 assert.equal(p.identityEvent(row).kind,'sign_in_unknown');
 });
