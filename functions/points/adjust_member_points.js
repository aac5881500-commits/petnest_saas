"use strict";
const admin = require("firebase-admin");
const {onCall, HttpsError} = require("../platform/inspection_write_guard");
const ROOT = "7FNrECQeqAca9Vu8lBBzTSdcJcg1";

async function adjustPoints(request, db) {
  if (!request.auth) throw new HttpsError("unauthenticated", "請先登入");
  const {shopId, userId, requestId, pointsChange, reason, note = ""} = request.data || {};
  if (![shopId, userId, requestId].every((v) => typeof v === "string" &&
      v.length > 0 && v.length <= 1500 && !v.includes("/")) ||
      !Number.isSafeInteger(pointsChange) || pointsChange === 0 ||
      Math.abs(pointsChange) > 1000000 || typeof reason !== "string" ||
      !reason.trim() || reason.length > 500 || typeof note !== "string" || note.length > 1000) {
    throw new HttpsError("invalid-argument", "點數調整資料無效");
  }
  const uid = request.auth.uid;
  return db.runTransaction(async (tx) => {
    const shop = db.doc(`shops/${shopId}`);
    const membership = await tx.get(db.doc(`shop_members/${shopId}_${uid}`));
    const shopSnap = await tx.get(shop);
    const m = membership.data() || {};
    const canonical = membership.exists && m.shopId === shopId && m.uid === uid;
    const allowed = uid === ROOT || shopSnap.data()?.ownerUid === uid ||
        canonical && (m.role === "owner" ||
          m.permissions?.manage_member_points === true);
    if (!allowed) throw new HttpsError("permission-denied", "沒有調整點數的權限");
    const member = await tx.get(shop.collection("members").doc(userId));
    if (!member.exists) throw new HttpsError("not-found", "找不到店家會員");
    const ref = shop.collection("member_points").doc(userId);
    const logRef = shop.collection("member_point_logs").doc(`manual_${requestId}`);
    const snap = await tx.get(ref);
    const prior = await tx.get(logRef);
    if (prior.exists) {
      const log = prior.data();
      if (log.userId !== userId || log.operatorUid !== uid || log.points !== pointsChange ||
          log.reason !== reason.trim() || log.note !== note.trim()) {
        throw new HttpsError("already-exists", "請求編號已被使用");
      }
      return {alreadyCompleted: true, balanceAfter: log.balanceAfter};
    }
    const p = snap.data() || {};
    const before = p.currentPoints ?? p.points ?? 0;
    const totalEarned = p.totalEarnedPoints ?? 0;
    const totalUsed = p.totalUsedPoints ?? 0;
    const after = before + pointsChange;
    if (![before, totalEarned, totalUsed, after].every(Number.isSafeInteger) ||
        before < 0 || after < 0 || totalEarned < 0 || totalUsed < 0 ||
        !Number.isSafeInteger(totalEarned + Math.max(0, pointsChange)) ||
        !Number.isSafeInteger(totalUsed + Math.max(0, -pointsChange))) {
      throw new HttpsError("failed-precondition", "點數不足或帳務資料無效");
    }
    const now = admin.firestore.FieldValue.serverTimestamp();
    tx.set(ref, {
      shopId, userId, currentPoints: after, points: after,
      totalEarnedPoints: totalEarned + Math.max(0, pointsChange),
      totalUsedPoints: totalUsed + Math.max(0, -pointsChange),
      ...(pointsChange > 0 ? {lastEarnedAt: now} : {lastUsedAt: now}),
      ...(!snap.exists ? {createdAt: now, totalExpiredPoints: 0} : {}),
      updatedAt: now,
    }, {merge: true});
    tx.create(logRef, {
      shopId, userId, operatorUid: uid,
      type: pointsChange > 0 ? "manualAdded" : "manualDeducted",
      points: pointsChange, balanceBefore: before, balanceAfter: after,
      reason: reason.trim(), note: note.trim(), sourceId: requestId,
      bookingId: "", rewardId: "", couponId: "", redemptionId: "",
      expireAt: null, createdAt: now,
    });
    return {alreadyCompleted: false, balanceAfter: after};
  });
}

exports.adjustMemberPoints = onCall({region: "asia-east1"},
    (request) => adjustPoints(request, admin.firestore()));
exports.adjustPoints = adjustPoints;
