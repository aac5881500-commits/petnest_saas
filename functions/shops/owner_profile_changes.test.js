"use strict";
const test = require("node:test"), assert = require("node:assert/strict");
const {createHandlers, normalizeUpdates, owns} = require("./owner_profile_changes");
const {buildReviewPlan} = require("../legal_pet/review_policy");
const now = 1800000000000;
const owner = {uid:"owner",token:{petnestSession:"s1"}};
const shop = {ownerUid:"owner",name:"測試店",phone:"0300000000",city:"新竹縣",district:"竹北市",address:"舊地址",bankName:"舊銀行",accountName:"舊戶名",accountNumber:"123456789",lineUrl:"https://lin.ee/old"};
const decoded = {uid:"owner",auth_time:now/1000,firebase:{sign_in_second_factor:"totp",second_factor_identifier:"factor1"}};
const user = {email:"owner@example.test",emailVerified:true,multiFactor:{enrolledFactors:[{uid:"factor1",factorId:"totp"}]}};
function setup() {
  const state = new Map([["shops/shop1",{...shop}]]);
  let time = now, proof = structuredClone(decoded), failNotice = false;
  const snapshot = data => ({exists:!!data,data:()=>data});
  const query = (collection, filters=[]) => ({collection,filters,where:(...f)=>query(collection,[...filters,f]),limit:()=>query(collection,filters)});
  const db = {doc:path=>({path,get:async()=>snapshot(state.get(path)),update:async data=>state.set(path,{...state.get(path),...data})}),collection:name=>query(name),
    runTransaction:async action=>{
      const writes=[];
      const tx={get:async ref=>ref.path ? snapshot(state.get(ref.path)) : {empty:![...state].some(([path,data])=>path.startsWith(ref.collection+"/")&&ref.filters.every(([k,op,v])=>op==="in"?v.includes(data[k]):data[k]===v))},
        create:(ref,data)=>writes.push(["create",ref.path,data]),update:(ref,data)=>writes.push(["update",ref.path,data]),set:(ref,data)=>writes.push(["set",ref.path,data])};
      const result=await action(tx);
      for(const [kind,path]of writes){if(failNotice&&path.startsWith("platform_shop_change_notices/"))throw Error("commit failed");if(kind==="create"&&state.has(path))throw Error("already exists");}
      for(const [kind,path,data]of writes)state.set(path,kind==="update"?{...state.get(path),...data}:data);
      return result;
    }};
  const h=createHandlers({db,auth:{verifyIdToken:async(token,revoke)=>{assert.equal(revoke,true);if(token==="invalid")throw Error("invalid token");return proof;},getUser:async()=>user},now:()=>time});
  return {state,h,setProof:d=>proof=d,advance:ms=>{time+=ms;proof={...structuredClone(decoded),auth_time:time/1000};},failNotice:()=>failNotice=true};
}
function request(updates={lineUrl:"https://lin.ee/new"},kind="profile",requestType="",requestId="r1",auth=owner){return {auth,data:{shopId:"shop1",requestId,kind,requestType,reason:kind==="review"?"更正資料":"",updates}};}
const confirmation=(id,auth=owner,token="valid")=>({auth,data:{challengeId:id,mfaIdToken:token}});
const review=(updates={phone:"0311111111"},type="phone",id="r1")=>request(updates,"review",type,id);
const bank={bankName:shop.bankName,accountName:shop.accountName,accountNumber:"987654321"};

test("protected data cannot use direct profile changes",()=>{
 for(const key of ["name","taxId","licenseNumber","phone","city","district","address","bankName","accountName","accountNumber","ownerUid"])assert.throws(()=>normalizeUpdates("profile",{[key]:"evil"},shop));
 assert.throws(()=>normalizeUpdates("bank",bank,shop));
});
test("validate review payload and social links",()=>{
 assert.throws(()=>normalizeUpdates("review:bank",{accountNumber:"123456789"},shop));
 assert.throws(()=>normalizeUpdates("review:address",{city:"新竹縣",district:"不存在",address:"新地址"},shop));
 assert.throws(()=>normalizeUpdates("review:taxId",{taxId:"1"},shop));
 assert.throws(()=>normalizeUpdates("profile",{lineUrl:"https://evil.test/a"},shop));
});
test("staff and cross-shop membership are not owner authorization",()=>{
 assert.equal(owns({}, {shopId:"shop1",uid:"owner",role:"staff"},"shop1","owner"),false);
 assert.equal(owns({}, {shopId:"other",uid:"owner",role:"owner"},"shop1","owner"),false);
});
test("anonymous, staff, other owner and inspection tokens cannot submit",async()=>{
 const s=setup();for(const auth of [null,{uid:"staff",token:{}},{uid:"other",token:{}},{...owner,token:{petnestInspection:true}}])await assert.rejects(s.h.prepare(request(undefined,undefined,undefined,undefined,auth)),e=>e.code==="permission-denied");
});
test("logged-in owner submits without MFA, official data stays unchanged",async()=>{
 const s=setup(),c=await s.h.prepare(review());
 assert.equal([...s.state.keys()].some(k=>k.startsWith("shop_change_requests/")),false);
 const result=await s.h.confirm({auth:owner,data:{challengeId:c.challengeId}});
 assert.equal(result.pending,true);assert.equal(s.state.get("shops/shop1").phone,shop.phone);
 const pending=s.state.get("shop_change_requests/"+c.challengeId);
 assert.equal(pending.policyVersion,3);assert.equal(pending.verificationMethod,"owner_session_v1");
 assert.equal(pending.mfaVerification,undefined);assert.equal(pending.status,"pending");
 assert.equal(s.state.get("platform_shop_change_notices/"+c.challengeId).stage,"pending");
});
test("social change is saved without requiring or claiming MFA",async()=>{
 const s=setup(),c=await s.h.prepare(request());await s.h.confirm({auth:owner,data:{challengeId:c.challengeId}});
 assert.equal(s.state.get("shops/shop1").lineUrl,"https://lin.ee/new");
 assert.equal(s.state.get("platform_shop_change_notices/"+c.challengeId).stage,"applied");
});
test("repeat confirmation creates only one pending request",async()=>{
 const s=setup(),c=await s.h.prepare(review());await s.h.confirm(confirmation(c.challengeId));const again=await s.h.confirm(confirmation(c.challengeId));
 assert.equal(again.alreadyCompleted,true);assert.equal([...s.state.keys()].filter(k=>k.startsWith("shop_change_requests/")).length,1);
});
test("pending and supplement requests block another same-item request",async()=>{
 for(const status of ["pending","supplement"]){const s=setup(),c=await s.h.prepare(review());await s.h.confirm(confirmation(c.challengeId));s.state.get("shop_change_requests/"+c.challengeId).status=status;const next=await s.h.prepare(review({phone:"0322222222"},"phone","r2"));await assert.rejects(s.h.confirm(confirmation(next.challengeId)),e=>e.code==="already-exists");}
});
test("legacy pending request without lock also prevents duplicate",async()=>{
 const s=setup();s.state.set("shop_change_requests/legacy",{shopId:"shop1",requestType:"phone",status:"pending"});const c=await s.h.prepare(review());await assert.rejects(s.h.confirm(confirmation(c.challengeId)),e=>e.code==="already-exists");
});
test("cancelled request can be resubmitted while preserving history",async()=>{
 const s=setup(),c=await s.h.prepare(review());await s.h.confirm(confirmation(c.challengeId));s.state.get("shop_change_requests/"+c.challengeId).status="cancelled";const next=await s.h.prepare(review({phone:"0322222222"},"phone","r2"));await s.h.confirm(confirmation(next.challengeId));assert.equal([...s.state.keys()].filter(k=>k.startsWith("shop_change_requests/")).length,2);
});
test("request remains tied to UID, session, current owner and current form version",async()=>{
 for(const mode of ["uid","session","owner","version"]){const s=setup(),c=await s.h.prepare(review());let auth=owner;if(mode==="uid")auth={uid:"other",token:owner.token};if(mode==="session")auth={...owner,token:{petnestSession:"different"}};if(mode==="owner")s.state.get("shops/shop1").ownerUid="other";if(mode==="version")s.state.get("owner_profile_change_challenges/"+c.challengeId).policyVersion=2;await assert.rejects(s.h.confirm(confirmation(c.challengeId,auth)),e=>e.code==="permission-denied");}
});
test("disabled or removed account cannot confirm",async()=>{
 const h=createHandlers({db:{},auth:{getUser:async()=>({disabled:true})}});
 await assert.rejects(h.confirm(confirmation("challenge")),e=>e.code==="permission-denied");
 const missing=createHandlers({db:{},auth:{getUser:async()=>{throw Error("not found");}}});
 await assert.rejects(missing.confirm(confirmation("challenge")),e=>e.code==="unauthenticated");
});
test("failed notification does not submit or consume form",async()=>{
 const s=setup(),c=await s.h.prepare(review());s.failNotice();await assert.rejects(s.h.confirm(confirmation(c.challengeId)));assert.equal(s.state.get("owner_profile_change_challenges/"+c.challengeId).used,false);assert.equal([...s.state.keys()].some(k=>k.startsWith("shop_change_requests/")),false);
});
test("bank proposed values stay private and do not alter official bank before approval",async()=>{
 const s=setup(),c=await s.h.prepare(review(bank,"bank"));await s.h.confirm(confirmation(c.challengeId));const pending=s.state.get("shop_change_requests/"+c.challengeId);assert.deepEqual(pending.newBank,bank);assert.equal(s.state.get("shops/shop1").accountNumber,shop.accountNumber);assert.equal(JSON.stringify(s.state.get("platform_shop_change_notices/"+c.challengeId)).includes(bank.accountNumber),false);
 const plan=buildReviewPlan({action:"approve",request:pending,shop});assert.equal(plan.error,"");assert.deepEqual(plan.shopPatch,bank);
});
test("stale data refuses both submission and approval",async()=>{
 const s=setup(),c=await s.h.prepare(review(bank,"bank"));s.state.get("shops/shop1").accountNumber="999999999";await assert.rejects(s.h.confirm(confirmation(c.challengeId)),e=>e.code==="aborted");
 const t=setup(),p=await t.h.prepare(review(bank,"bank"));await t.h.confirm(confirmation(p.challengeId));const plan=buildReviewPlan({action:"approve",request:t.state.get("shop_change_requests/"+p.challengeId),shop:{...shop,accountNumber:"changed"}});assert.match(plan.error,/送件後變更/);
});
test("existing correctly verified v2 request is still reviewable",()=>{
 const pending={policyVersion:2,mfaVerification:"native_totp_v1",mfaVerifiedAt:1,before:{phone:shop.phone},status:"pending",requestType:"phone",newValue:"0311111111"};
 assert.equal(buildReviewPlan({action:"approve",request:pending,shop}).error,"");
});
test("review approval requires trusted v3 source marker",()=>{
 const pending={policyVersion:3,verificationMethod:"fake",status:"pending",requestType:"phone",newValue:"0311111111"};assert.match(buildReviewPlan({action:"approve",request:pending,shop}).error,/來源/);
});
test("address certification is removed only when platform approves",async()=>{
 const s=setup();s.state.set("shops/shop1",{...shop,licenseVerified:true,isPublic:true,licenseNumber:"A1234567"});const c=await s.h.prepare(review({city:"新竹縣",district:"竹北市",address:"新地址"},"address"));await s.h.confirm(confirmation(c.challengeId));assert.equal(s.state.get("shops/shop1").licenseVerified,true);const plan=buildReviewPlan({action:"approve",request:s.state.get("shop_change_requests/"+c.challengeId),shop:s.state.get("shops/shop1")});assert.equal(plan.shopPatch.licenseVerified,false);assert.equal(plan.clearLinkId,"A1234567");
});
