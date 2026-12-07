const fs=require('node:fs'),path=require('node:path'),test=require('node:test');
const {initializeTestEnvironment,assertFails,assertSucceeds}=require('@firebase/rules-unit-testing');
const {doc,setDoc,updateDoc,Timestamp}=require('firebase/firestore');
let env;
const now=new Date(Date.now()+8*3600000);const today=Date.UTC(now.getUTCFullYear(),now.getUTCMonth(),now.getUTCDate())-8*3600000;
test.before(async()=>{env=await initializeTestEnvironment({projectId:'demo-care-entry-policy',firestore:{rules:fs.readFileSync(path.resolve(__dirname,'../../firestore.rules'),'utf8')}});});
test.after(async()=>env?.cleanup());
async function seed(id,policy){await env.withSecurityRulesDisabled(async c=>{
 const db=c.firestore();await setDoc(doc(db,'shops/s'),{ownerUid:'owner'});await setDoc(doc(db,'shop_members/s_owner'),{shopId:'s',uid:'owner',role:'owner'});
 await setDoc(doc(db,'shop_members/s_worker'),{shopId:'s',uid:'worker',role:'staff',permissions:{manage_bookings:true}});
 await setDoc(doc(db,`bookings/${id}`),{shopId:'s',userId:'customer',status:'checked_in',...(policy?{careEntryPolicy:policy}:{})});
});}
const db=uid=>env.authenticatedContext(uid).firestore();
const record=(bookingId,time)=>({shopId:'s',bookingId,roomId:'r',sessionIndex:0,recordDate:Timestamp.fromMillis(time),values:{temperature:28}});
test('today and missed reports allowed during stay; future dates denied',async()=>{
 await seed('default');await assertSucceeds(setDoc(doc(db('worker'),'daily_care_records/today'),record('default',today)));
 await assertFails(setDoc(doc(db('worker'),'daily_care_records/future'),record('default',today+86400000)));
 await env.withSecurityRulesDisabled(c=>setDoc(doc(c.firestore(),'daily_care_records/old'),record('default',today-86400000)));
 await assertSucceeds(updateDoc(doc(db('worker'),'daily_care_records/old'),{values:{temperature:27}}));
 await assertSucceeds(setDoc(doc(db('worker'),'daily_care_records/past'),record('default',today-86400000)));
});
test('owner selected override permits past and future, another order stays restricted',async()=>{
 await seed('override',{dailyReportSameDay:false});await seed('other');
 await assertSucceeds(setDoc(doc(db('worker'),'daily_care_records/pastOverride'),record('override',today-86400000)));
 await assertSucceeds(setDoc(doc(db('worker'),'daily_care_records/futureOverride'),record('override',today+86400000)));
 await assertFails(setDoc(doc(db('worker'),'daily_care_records/otherFuture'),record('other',today+86400000)));
});
test('owner staff and customer cannot bypass callable by direct policy write',async()=>{
 await seed('guarded');for(const uid of ['owner','worker','customer'])await assertFails(updateDoc(doc(db(uid),'bookings/guarded'),{careEntryPolicy:{dailyReportSameDay:false}}));
});

test('actual checkout or settlement locks all dates including missed reports',async()=>{
 for(const [id,patch] of [['checkedout',{status:'checked_out'}],['settled',{settlementConfirmed:true}],['completed',{status:'completed'}]]){
  await seed(id);
  await env.withSecurityRulesDisabled(c=>updateDoc(doc(c.firestore(),`bookings/${id}`),patch));
  await assertFails(setDoc(doc(db('worker'),`daily_care_records/locked-${id}`),record(id,today-86400000)));
 }
});
