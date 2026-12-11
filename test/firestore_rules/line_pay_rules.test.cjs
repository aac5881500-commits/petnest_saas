const test=require('node:test'),fs=require('node:fs');
const {initializeTestEnvironment,assertFails}=require('@firebase/rules-unit-testing');
const {doc,getDoc,setDoc,updateDoc,collection,getDocs}=require('firebase/firestore');
let env;
test.before(async()=>{
 if(process.env.FIRESTORE_EMULATOR_HOST!=='127.0.0.1:8198')throw Error('Local emulator required');
 env=await initializeTestEnvironment({projectId:'demo-linepay-rules',firestore:{host:'127.0.0.1',port:8198,rules:fs.readFileSync(process.env.LINE_PAY_RULES_FILE||'firestore.rules','utf8')}});
 await env.withSecurityRulesDisabled(async c=>{
  const db=c.firestore();await setDoc(doc(db,'shops/LP_RULES'),{ownerUid:'owner',name:'shop',isPublic:true,linePaySetting:{reviewStatus:'pending',enabled:false}});
  await setDoc(doc(db,'shop_members/LP_RULES_owner'),{uid:'owner',shopId:'LP_RULES',role:'owner'});
  for(const path of ['line_pay_credentials/LP_RULES','line_pay_credentials/LP_RULES/versions/rev','line_pay_requests/request','line_pay_order_locks/lock','line_pay_review_logs/log'])await setDoc(doc(db,path),{channelSecret:'dummy-local-secret'});
 });
});
test.after(async()=>{if(env)await env.cleanup();});
for(const uid of ['owner','member','7FNrECQeqAca9Vu8lBBzTSdcJcg1',null]){
 test((uid||'anonymous')+'不能讀密鑰／返回token或直接偽造審核',async()=>{
  const db=(uid?env.authenticatedContext(uid):env.unauthenticatedContext()).firestore();
  for(const path of ['line_pay_credentials/LP_RULES','line_pay_credentials/LP_RULES/versions/rev','line_pay_requests/request','line_pay_order_locks/lock','line_pay_review_logs/log']){
   await assertFails(getDoc(doc(db,path)));await assertFails(setDoc(doc(db,path),{channelSecret:'injection'}));
  }
  await assertFails(getDocs(collection(db,'line_pay_credentials')));
  await assertFails(updateDoc(doc(db,'shops/LP_RULES'),{linePaySetting:{reviewStatus:'approved',enabled:true,environment:'production'}}));
 });
}
