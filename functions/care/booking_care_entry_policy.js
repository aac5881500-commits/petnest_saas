/* eslint-disable require-jsdoc, max-len */
const admin = require("firebase-admin");
const {onCall, HttpsError} = require("../platform/inspection_write_guard");
const {getShopMember, isRootAdmin} = require("../daycare/daycare_utils");
const {careEntryPolicy} = require("../platform/booking_time_test");
exports.saveBookingCareEntryPolicy=onCall({region: "asia-east1"}, async (req)=>{
  const fail=(ok, code, message)=>{
    if (!ok) throw new HttpsError(code, message);
  };
  fail(req.auth, "unauthenticated", "請先登入");
  const {bookingId, policy, expectedRevision}=req.data||{};
  fail(typeof bookingId==="string"&&bookingId.length>0&&!bookingId.includes("/"), "invalid-argument", "訂單不正確");
  const keys=["medicationOneHour", "serviceOneHour", "dailyReportSameDay"];
  fail(policy&&Object.keys(policy).length===3&&keys.every((k)=>typeof policy[k]==="boolean"), "invalid-argument", "防呆設定格式不正確");
  fail(Number.isInteger(expectedRevision)&&expectedRevision>=0, "invalid-argument", "缺少設定版本");
  const db=admin.firestore(); const ref=db.collection("bookings").doc(bookingId);
  const first=await ref.get(); fail(first.exists, "not-found", "找不到訂單");
  const shopId=first.data().shopId;
  const member=await getShopMember(shopId, req.auth.uid);
  const shop=await db.collection("shops").doc(shopId).get();
  fail(isRootAdmin(req.auth.uid)||(member&&member.active!==false&&member.role==="owner")||(shop.exists&&shop.data().ownerUid===req.auth.uid), "permission-denied", "只有店主可以調整本筆防呆設定");
  return db.runTransaction(async (tx)=>{
    const snap=await tx.get(ref); const b=snap.data();
    fail(b&&b.shopId===shopId, "failed-precondition", "訂單已變動");
    fail(!["cancelled", "checked_out", "completed", "no_show", "rejected", "expired"].includes(b.status)&&!b.settlementConfirmed&&!b.settledAt&&!b.settlementLocked&&!(typeof b.finalSettlementAmount==="number"&&Number.isFinite(b.finalSettlementAmount)), "failed-precondition", "已取消、退房或結算的訂單不能調整");
    const revision=Number((b.careEntryPolicy || {}).revision||0);
    fail(revision===expectedRevision, "aborted", "設定已被更新，請關閉後重新開啟");
    const value={...careEntryPolicy({careEntryPolicy: policy}), revision: revision+1, updatedBy: req.auth.uid, updatedAt: admin.firestore.FieldValue.serverTimestamp()};
    tx.set(ref.collection("careEntryPolicyHistory").doc(String(revision+1)), {before: careEntryPolicy(b), after: policy, by: req.auth.uid, createdAt: admin.firestore.FieldValue.serverTimestamp()});
    tx.update(ref, {careEntryPolicy: value, updatedAt: admin.firestore.FieldValue.serverTimestamp()});
    return {ok: true, revision: revision+1};
  });
});
