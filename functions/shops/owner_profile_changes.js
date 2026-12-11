"use strict";
const crypto = require("node:crypto");
const {isDeepStrictEqual} = require("node:util");
const admin = require("firebase-admin");
const {onCall, HttpsError} = require("../platform/inspection_write_guard");
const {TAIWAN_PLACES} = require("../legal_pet/taiwan_places");
const {canReadSecurity} = require("../security/security_monitor_policy");
const hash = value => crypto.createHash("sha256").update(value).digest("hex");
const PROFILE = ["lineUrl", "igUrl", "fbUrl", "showTaxId"];
const REVIEW = {name:["name"],licenseNumber:["licenseNumber"],taxId:["taxId"],phone:["phone"],address:["city","district","address"],bank:["bankName","accountName","accountNumber"]};
const BANK = ["bankName", "accountName", "accountNumber"];
const LABELS = {name:"店名",licenseNumber:"特寵字號",taxId:"統編",phone:"電話",city:"縣市",district:"區域",address:"地址",lineUrl:"LINE",igUrl:"Instagram",fbUrl:"Facebook",showTaxId:"顯示統編",bankName:"銀行名稱",accountName:"戶名",accountNumber:"銀行帳號"};
function fail(code, message) { throw new HttpsError(code, message); }
function identifier(value) {
  if (typeof value !== "string" || !/^[a-zA-Z0-9_-]{1,150}$/.test(value)) fail("invalid-argument", "資料識別碼無效");
  return value;
}
function identity(request) {
  if (!request.auth || request.auth.token?.petnestInspection) fail("permission-denied", "僅限店主操作");
  return request.auth.uid;
}
function owns(shop, member, shopId, uid) {
  return shop?.ownerUid === uid || member?.shopId === shopId && member.uid === uid && member.role === "owner";
}
function normalizeUpdates(kind, input, shop) {
  const allowed = kind === "profile" ? PROFILE : kind.startsWith("review:") ? REVIEW[kind.slice(7)] || [] : [];
  if (!input || typeof input !== "object" || Array.isArray(input) || !Object.keys(input).length || !allowed.length ||
      Object.keys(input).some(key => !allowed.includes(key))) fail("invalid-argument", "重要資料須送平台審核，不能直接修改");
  const patch = {};
  for (const [key,value] of Object.entries(input)) {
    if (key === "showTaxId") { if (typeof value !== "boolean") fail("invalid-argument", "資料格式錯誤"); patch[key]=value; }
    else {
      if (typeof value !== "string" || value.length > 300 || /[\x00-\x1f]/.test(value)) fail("invalid-argument", "資料格式錯誤");
      patch[key]=value.trim();
    }
  }
  if (kind.startsWith("review:") && allowed.some(k => !(k in patch))) fail("invalid-argument", "請填寫完整申請資料");
  for (const key of ["name","licenseNumber","taxId"]) if (key in patch && !patch[key]) fail("invalid-argument", "申請資料不能空白");
  if ("taxId" in patch && !/^\d{8}$/.test(patch.taxId)) fail("invalid-argument", "統編須為八位數字");
  const next={...shop,...patch};
  if (kind !== "review:bank") {
    if ("phone" in patch && !/^(?:0\d{8,11}|\+886\d{8,10})$/.test(patch.phone.replace(/[\s().-]/g,""))) fail("invalid-argument", "請輸入有效電話");
    if (["city","district","address"].some(k=>k in patch) &&
        (!TAIWAN_PLACES[next.city]?.includes(next.district) || !next.address?.trim())) fail("invalid-argument", "請填寫正確縣市、區域與地址");
    for (const key of ["lineUrl","igUrl","fbUrl"]) {
      if (!(key in patch) || !patch[key]) continue;
      let url;try{url=new URL(patch[key]);}catch{fail("invalid-argument","請使用完整 HTTPS 社群網址");}
      const hosts={lineUrl:["line.me","www.line.me","page.line.me","lin.ee"],igUrl:["instagram.com","www.instagram.com"],fbUrl:["facebook.com","www.facebook.com","fb.com","www.fb.com","m.facebook.com","fb.me","www.fb.me"]};
      if(url.protocol!=="https:"||url.username||url.password||!hosts[key].includes(url.hostname)) fail("invalid-argument","社群網址不符合允許的網站");
    }
  } else {
    if (BANK.some(key=>!(key in patch)) || !patch.bankName || !patch.accountName ||
        !/^\d{5,30}$/.test(patch.accountNumber)) fail("invalid-argument","請填寫銀行、戶名與正確數字帳號");
  }
  return Object.fromEntries(Object.entries(patch).filter(([key,value])=>!isDeepStrictEqual(value,shop[key] ?? (key==="showTaxId"?true:""))));
}
function masked(key,value) {
  if (BANK.includes(key)) return value ? "****"+String(value).slice(-4) : "未設定";
  return value == null ? "未設定" : String(value).slice(0,300);
}
function createHandlers({db,auth,now=Date.now}) {
  async function prepare(request) {
    const uid=identity(request),data=request.data||{},shopId=identifier(data.shopId),requestId=identifier(data.requestId);
    if (!["profile","review"].includes(data.kind)) fail("invalid-argument", "不支援直接變更重要資料");
    const requestType = data.kind === "review" ? data.requestType : "";
    if (data.kind === "review" && !Object.hasOwn(REVIEW, requestType)) fail("invalid-argument", "申請類型無效");
    const mode = data.kind === "review" ? "review:" + requestType : "profile";
    const reason = data.kind === "review" ? String(data.reason || "").trim() : "";
    if (data.kind === "review" && (!reason || reason.length > 1000)) fail("invalid-argument", "請填寫一千字內的修改原因");
    const id=hash(uid+":"+requestId),ref=db.doc("owner_profile_change_challenges/"+id);
    return db.runTransaction(async tx=>{
      const shopRef=db.doc("shops/"+shopId),shop=(await tx.get(shopRef)).data();
      const member=(await tx.get(db.doc(`shop_members/${shopId}_${uid}`))).data();
      if(!shop||!owns(shop,member,shopId,uid))fail("permission-denied","僅店主可以修改這間店家資料");
      const updates=normalizeUpdates(mode,data.updates,shop);
      if(!Object.keys(updates).length){if(data.kind === "review") fail("failed-precondition","申請內容與原資料相同，不需送件"); return {unchanged:true};}
      const old=(await tx.get(ref)).data();
      if(old){
        if(old.shopId!==shopId||old.kind!==data.kind||old.requestType!==requestType||old.reason!==reason||!isDeepStrictEqual(old.updates,updates))fail("already-exists","請求編號已使用，請重新確認修改");
        if(old.expiresAt<=now())fail("deadline-exceeded","確認已逾時，請重新開啟表單");
        return {challengeId:id,changes:old.changes};
      }
      const dependencies = new Set([...Object.keys(updates),"ownerUid"]);
      if (data.kind === "review") REVIEW[requestType].forEach(k => dependencies.add(k));
      if (["city","district","address"].some(k => k in updates)) ["city","district","address"].forEach(k => dependencies.add(k));
      const before=Object.fromEntries([...dependencies].map(key=>[key,shop[key]??null]));
      const changes=Object.entries(updates).map(([key,value])=>({field:key,label:LABELS[key],before:masked(key,before[key]),after:masked(key,value)}));
      const time=now();
      tx.create(ref,{uid,shopId,kind:data.kind,requestType,reason,policyVersion:3,updates,before,changes,createdAt:time,expiresAt:time+600000,
        sessionId:request.auth.token?.petnestSession||"",used:false});
      return {challengeId:id,changes};
    });
  }
  async function confirm(request) {
    const uid=identity(request),data=request.data||{},id=identifier(data.challengeId);
    let user;
    try {user=await auth.getUser(uid);} catch {fail("unauthenticated","登入已失效，請重新登入");}
    if (user.disabled) fail("permission-denied","此帳號目前無法操作");
    const ref=db.doc("owner_profile_change_challenges/"+id);
    const time=now();
    return db.runTransaction(async tx=>{
      const c=(await tx.get(ref)).data();
      if(!c||c.policyVersion!==3||c.uid!==uid||c.sessionId!==(request.auth.token?.petnestSession||""))fail("permission-denied","修改授權不屬於目前店主工作階段");
      const shopRef=db.doc("shops/"+c.shopId),shop=(await tx.get(shopRef)).data();
      const member=(await tx.get(db.doc(`shop_members/${c.shopId}_${uid}`))).data();
      if(!shop||!owns(shop,member,c.shopId,uid))fail("permission-denied","店主權限已變更，不能儲存");
      if(c.used)return {ok:true,noticeId:id,alreadyCompleted:true};
      if(c.expiresAt<=time)fail("deadline-exceeded","確認已逾時，請重新開啟表單");
      for(const [key,value]of Object.entries(c.before))if(!isDeepStrictEqual(shop[key]??null,value))fail("aborted","資料已被更新，請重新載入後確認");
      const stamp=admin.firestore.FieldValue.serverTimestamp();
      let patch;
      if (c.kind === "review") {
        if (!Object.hasOwn(REVIEW, c.requestType)) fail("invalid-argument", "申請類型無效");
        const fields = Object.fromEntries(REVIEW[c.requestType].map(k => [k, shop[k] || ""]));
        patch = normalizeUpdates("review:" + c.requestType, {...fields,...c.updates}, shop);
        const lockRef = db.doc("shop_change_request_locks/" + hash(c.shopId + ":" + c.requestType));
        const lock = (await tx.get(lockRef)).data();
        const active = lock?.requestId ? (await tx.get(db.doc("shop_change_requests/" + lock.requestId))).data() : null;
        if (active && ["pending","supplement"].includes(active.status)) fail("already-exists", "此項目已有待審或補件申請，不能重複送出");
        const legacy = await tx.get(db.collection("shop_change_requests").where("shopId","==",c.shopId).where("requestType","==",c.requestType).where("status","in",["pending","supplement"]).limit(1));
        if (!legacy.empty) fail("already-exists", "此項目已有待審或補件申請，不能重複送出");
        const target = {...fields,...patch};
        const currentValue = REVIEW[c.requestType].map(k => String(shop[k] || "")).join(" / ");
        const newValue = REVIEW[c.requestType].map(k => String(target[k] || "")).join(" / ");
        tx.create(db.doc("shop_change_requests/" + id), {
          shopId:c.shopId,shopName:shop.name || "",applicantUid:uid,applicantEmail:user.email || "",
          requestType:c.requestType,status:"pending",reason:c.reason,currentValue,newValue,
          requestedUpdates:target,before:c.before,changes:c.changes,policyVersion:3,
          verificationMethod:"owner_session_v1",createdAt:stamp,
          ...(c.requestType === "address" ? {newCity:target.city,newDistrict:target.district,newAddress:target.address} : {}),
          ...(c.requestType === "bank" ? {newBank:target} : {}),
        });
        tx.set(lockRef,{shopId:c.shopId,requestType:c.requestType,requestId:id,updatedAt:stamp});
      } else if (c.kind === "profile") {
        patch = normalizeUpdates("profile",c.updates,shop);
        tx.update(shopRef,{...patch,updatedAt:stamp});
      } else {
        fail("permission-denied", "舊修改授權已停用，請重新申請");
      }
      tx.update(ref,{used:true,usedAt:time});
      const notice={shopId:c.shopId,shopName:shop.name||"",actorUid:uid,kind:c.kind,
        requestType:c.requestType || "",requestId:c.kind === "review" ? id : "",stage:c.kind === "review" ? "pending" : "applied",
        changes:c.changes,createdAt:stamp,at:time,readBy:[],addressCertificationReset:false};
      tx.create(db.doc("platform_shop_change_notices/"+id),notice);
      tx.create(db.doc("action_logs/owner_profile_"+id),{...notice,type:c.kind === "review" ? "owner_profile_change_requested" : "owner_profile_self_change",operatorUid:uid});
      return {ok:true,noticeId:id,requestId:c.kind === "review" ? id : "",pending:c.kind === "review",alreadyCompleted:false};
    });
  }
  async function markRead(request){
    const uid=identity(request);const operator=(await db.doc("platform_users/"+uid).get()).data();
    if(!canReadSecurity(uid,operator))fail("permission-denied","沒有平台通知權限");
    const id=identifier(request.data?.noticeId);
    await db.doc("platform_shop_change_notices/"+id).update({readBy:admin.firestore.FieldValue.arrayUnion(uid)});
    return {ok:true};
  }
  return {prepare,confirm,markRead};
}
function handlers(){return createHandlers({db:admin.firestore(),auth:admin.auth()});}
exports.prepareOwnerProfileChange=onCall({region:"asia-east1"},r=>handlers().prepare(r));
exports.confirmOwnerProfileChange=onCall({region:"asia-east1"},r=>handlers().confirm(r));
exports.markOwnerProfileNoticeRead=onCall({region:"asia-east1"},r=>handlers().markRead(r));
exports.createHandlers=createHandlers;exports.normalizeUpdates=normalizeUpdates;exports.owns=owns;
