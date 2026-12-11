"use strict";
const admin=require("firebase-admin");
const {onCall,HttpsError}=require("../platform/inspection_write_guard");
const policy=require("./security_monitor_policy");
function googleApi(projectId,credential=admin.credential.applicationDefault(),fetcher=fetch){
  return async (url,body)=>{
    const token=await credential.getAccessToken();
    const response=await fetcher(url,{method:body?"POST":"GET",headers:{Authorization:"Bearer "+token.access_token,"Content-Type":"application/json"},
      ...(body?{body:JSON.stringify(body)}:{}),signal:AbortSignal.timeout(12000)});
    if(!response.ok){const error=new Error("Monitoring source unavailable");error.status=response.status;throw error;}
    return response.json();
  };
}
async function readIdentityActivity(projectId,since,api){
  try {
    const config=await api(`https://identitytoolkit.googleapis.com/admin/v2/projects/${projectId}/config`);
    if(config.monitoring?.requestLogging?.enabled!==true)return {status:"disabled",events:[],truncated:false};
    const events=[];let pageToken;let pages=0;
    do {
      const data=await api("https://logging.googleapis.com/v2/entries:list",{
        resourceNames:["projects/"+projectId],pageSize:200,orderBy:"timestamp desc",
        filter:`logName="projects/${projectId}/logs/identitytoolkit.googleapis.com%2Frequests" AND timestamp>="${new Date(since).toISOString()}" AND (jsonPayload.methodName:"SignInWith" OR protoPayload.methodName:"SignInWith")`,
        ...(pageToken?{pageToken}:{}),
      });
      events.push(...(data.entries||[]).map(policy.identityEvent).filter(Boolean));pageToken=data.nextPageToken;pages++;
    }while(pageToken&&pages<5);
    return {status:"connected",events,truncated:!!pageToken};
  }catch(error){return {status:error.status===403?"permission_required":error.status===404?"not_available":"unavailable",events:[],truncated:false};}
}
async function overview(request,{db,identity,now=Date.now}){
  const auth=request.auth;
  if(!auth||auth.token?.petnestInspection)throw new HttpsError("permission-denied","沒有查看安全監測的權限");
  const operator=auth.uid===policy.ROOT?null:(await db.doc("platform_users/"+auth.uid).get()).data();
  if(!policy.canReadSecurity(auth.uid,operator))throw new HttpsError("permission-denied","沒有查看安全監測的權限");
  const hours=request.data?.hours??24;
  if(![1,24,168].includes(hours))throw new HttpsError("invalid-argument","查詢期間無效");
  const at=now(),since=at-hours*3600000;
  const [snapshot,activity]=await Promise.all([
    db.collection("platform_security_events").where("occurredAt",">=",admin.firestore.Timestamp.fromMillis(since))
      .orderBy("occurredAt","desc").limit(1001).get(),identity(since),
  ]);
  const own=snapshot.docs.slice(0,1000).map(doc=>policy.safeEvent({...doc.data(),id:doc.id})).filter(Boolean);
  const summary=policy.summarize([...own,...activity.events]);
  return {...summary,events:summary.events.slice(0,200).map(({accountKey,...event})=>event),at,since,hours,
    sampled:summary.events.length,truncated:snapshot.docs.length>1000||activity.truncated,
    sources:{identity:{status:activity.status},application:{status:"connected"}},
    thresholds:{failuresPerIp:10,windowMinutes:5,failuresBeforeSuccess:5},
  };
}
exports.getPlatformSecurityOverview=onCall({region:"asia-east1",timeoutSeconds:90,maxInstances:3},request=>{
  const projectId=process.env.GCLOUD_PROJECT||admin.app().options.projectId;
  return overview(request,{db:admin.firestore(),identity:since=>readIdentityActivity(projectId,since,googleApi(projectId))});
});
exports.overview=overview;exports.readIdentityActivity=readIdentityActivity;exports.googleApi=googleApi;
