/* eslint-disable require-jsdoc */
// 檔案名稱：functions/bookings/append_booking_payment_proof.js
// 功能說明：客戶／店家追加付款回傳照片紀錄（不覆蓋既有單張欄位與舊檔）

const admin = require("firebase-admin");
const {planManualInitialPayment} = require("./manual_initial_payment");
const {onCall, HttpsError} = require("../platform/inspection_write_guard");
const {
  hasShopPermission,
  isRootAdmin,
  normalizeString,
  toInt,
} = require("../daycare/daycare_utils");

function normalizeProofPurpose(value) {
  const raw = normalizeString(value) || "deposit";
  if (raw === "top_up" || raw === "additional") {
    return "balance";
  }
  if (raw === "deposit" || raw === "balance" || raw === "full") {
    return raw;
  }
  throw new HttpsError("invalid-argument", "付款類型不正確");
}

function isInitialProof(purpose) {
  return purpose === "deposit" || purpose === "full";
}

const LEGACY_IMAGE_FIELDS = [
  "transferImageUrl",
  "transferImagePath",
  "settlementTopUpTransferImageUrl",
  "settlementTopUpTransferImagePath",
];

function buildPaymentProofRecord({
  proofId,
  imageUrl,
  storagePath,
  purpose,
  amount,
  last5,
  submittedBy,
  submittedAt,
}) {
  return {
    proofId,
    imageUrl,
    storagePath,
    purpose,
    amount,
    last5,
    submittedAt,
    submittedBy,
  };
}

function readProofPurpose(proof) {
  const data = proof && typeof proof === "object" ? proof : {};
  try {
    return normalizeProofPurpose(data.purpose);
  } catch (error) {
    return "deposit";
  }
}

function isUnconfirmedProof(proof) {
  const data = proof && typeof proof === "object" ? proof : {};
  return data.confirmedAt == null || data.confirmedAt === "";
}

/**
 * 只更新同 purpose、尚未確認的最新一筆 last5。
 * 沒有同用途照片時不改其他用途的 record。
 *
 * @param {Array} proofs
 * @param {string} purpose
 * @param {string} last5
 * @return {{proofs: Array, updated: boolean}}
 */
function applyLast5ToProofs(proofs, purpose, last5) {
  const list = Array.isArray(proofs) ? proofs.map((item) => {
    return item && typeof item === "object" ? {...item} : {};
  }) : [];
  let targetIndex = -1;
  for (let i = list.length - 1; i >= 0; i -= 1) {
    if (readProofPurpose(list[i]) !== purpose) {
      continue;
    }
    if (!isUnconfirmedProof(list[i])) {
      continue;
    }
    targetIndex = i;
    break;
  }
  if (targetIndex < 0) {
    return {proofs: Array.isArray(proofs) ? proofs : [], updated: false};
  }
  list[targetIndex] = {
    ...list[targetIndex],
    last5,
  };
  return {proofs: list, updated: true};
}

function last5LegacyMeta(purpose, last5, now) {
  if (isInitialProof(purpose)) {
    return {
      transferLast5: last5,
      depositStatus: "pending_review",
      depositSubmittedAt: now,
    };
  }
  return {
    settlementTopUpTransferLast5: last5,
    settlementTopUpStatus: "pending_review",
    settlementTopUpSubmittedAt: now,
  };
}

function imageAppendBookingFields(purpose, hasLast5) {
  const keys = ["paymentProofs", "updatedAt"];
  if (isInitialProof(purpose)) {
    keys.push("depositStatus", "depositSubmittedAt");
    if (hasLast5) {
      keys.push("transferLast5");
    }
  } else {
    keys.push("settlementTopUpStatus", "settlementTopUpSubmittedAt");
    if (hasLast5) {
      keys.push("settlementTopUpTransferLast5");
    }
  }
  return keys;
}


function assertInitialProofEditable(booking) {
  if (["cancelled", "completed", "checked_out", "expired", "rejected", "no_show"].includes(normalizeString(booking.status)) ||
      booking.settlementConfirmed === true || booking.settledAt ||
      typeof booking.finalSettlementAmount === "number" || !planManualInitialPayment(booking).ok) {
    throw new HttpsError("failed-precondition", "這筆付款已確認或訂單已結束，無法重新回傳");
  }
}
function reviseInitialProofs(proofs, purpose, replacementId) {
  return (Array.isArray(proofs) ? proofs : []).map((proof) => {
    if (!proof || !isInitialProof(readProofPurpose(proof)) || !isUnconfirmedProof(proof) ||
        proof.reviewStatus === "superseded") return proof;
    return {...proof, reviewStatus: "superseded", replacedBy: replacementId};
  });
}
function initialCorrectionUpdate(booking, {reason, expectedProofId, uid, at}) {
  assertInitialProofEditable(booking);
  if (booking.depositStatus !== "pending_review") {
    throw new HttpsError("failed-precondition", "目前沒有待核對的付款資料，請重新整理");
  }
  const list = Array.isArray(booking.paymentProofs) ? booking.paymentProofs : [];
  const initial = list.filter((p) => p && isInitialProof(readProofPurpose(p)));
  const latest = initial[initial.length - 1];
  if (normalizeString(latest?.proofId) !== normalizeString(expectedProofId)) {
    throw new HttpsError("aborted", "客戶已更新付款資料，請重新查看最新照片");
  }
  if (!reason || reason.length > 200) throw new HttpsError("invalid-argument", "請填寫200字內的退回原因");
  return {
    depositStatus: "needs_correction", paymentProofCorrectionReason: reason,
    paymentProofCorrectionAt: at, paymentProofCorrectionBy: uid,
    paymentProofs: list.map((p) => p === latest ? {...p, reviewStatus: "needs_correction",
      reviewReason: reason, reviewedAt: at, reviewedBy: uid} : p),
  };
}
exports.assertInitialProofEditable = assertInitialProofEditable;
exports.reviseInitialProofs = reviseInitialProofs;
exports.initialCorrectionUpdate = initialCorrectionUpdate;

exports.normalizeProofPurpose = normalizeProofPurpose;
exports.buildPaymentProofRecord = buildPaymentProofRecord;
exports.applyLast5ToProofs = applyLast5ToProofs;
exports.LEGACY_IMAGE_FIELDS = LEGACY_IMAGE_FIELDS;
exports.last5LegacyMeta = last5LegacyMeta;
exports.imageAppendBookingFields = imageAppendBookingFields;

exports.appendBookingPaymentProof = onCall(
    {region: "asia-east1"},
    async (request) => {
      if (!request.auth) {
        throw new HttpsError("unauthenticated", "請先登入");
      }
      const uid = request.auth.uid;
      const data = request.data || {};
      const bookingId = normalizeString(data.bookingId);
      const action = normalizeString(data.action) || "append";
      if (!["append", "request_correction"].includes(action)) throw new HttpsError("invalid-argument", "不支援的操作");
      const imageUrl = normalizeString(data.imageUrl);
      const storagePath = normalizeString(data.storagePath);
      let purpose;
      try {
        purpose = normalizeProofPurpose(data.purpose);
      } catch (error) {
        throw error;
      }
      const last5 = normalizeString(data.last5);
      const amount = toInt(data.amount, 0);
      if (!bookingId) {
        throw new HttpsError("invalid-argument", "缺少訂單");
      }
      if (action === "append" && !imageUrl && !last5) {
        throw new HttpsError("invalid-argument", "缺少照片資料");
      }

      const firestore = admin.firestore();
      const bookingRef = firestore.collection("bookings").doc(bookingId);
      return firestore.runTransaction(async (transaction) => {
        const snap = await transaction.get(bookingRef);
        if (!snap.exists) {
          throw new HttpsError("not-found", "找不到訂單");
        }
        const booking = snap.data() || {};
        const shopId = normalizeString(booking.shopId);
        const owner = normalizeString(booking.userId) === uid;
        const daycare = normalizeString(booking.bookingKind) === "daycare" ||
          normalizeString(booking.serviceType) === "daycare";
        const key = daycare ? "manage_daycare_bookings" : "manage_bookings";
        const canReview = isRootAdmin(uid) || await hasShopPermission(shopId, uid, key) ||
          (key !== "manage_bookings" && await hasShopPermission(shopId, uid, "manage_bookings"));
        const permitted = owner || canReview;
        if (!permitted) {
          throw new HttpsError("permission-denied", "沒有上傳付款回傳照片的權限");
        }
        if (normalizeString(booking.status) === "cancelled") {
          throw new HttpsError("failed-precondition", "已取消的訂單無法上傳");
        }

        const now = admin.firestore.FieldValue.serverTimestamp();
        if (action === "request_correction") {
          if (!canReview) throw new HttpsError("permission-denied", "只有店家可退回付款資料");
          const patch = initialCorrectionUpdate(booking, {
            reason: normalizeString(data.reason), expectedProofId: data.expectedProofId, uid,
            at: admin.firestore.Timestamp.now(),
          });
          transaction.update(bookingRef, {...patch, updatedAt: now});
          return {ok: true};
        }
        if (isInitialProof(purpose)) assertInitialProofEditable(booking);
        if (isInitialProof(purpose) && booking.depositStatus === "needs_correction" && !imageUrl) {
          throw new HttpsError("failed-precondition", "請重新選擇正確的轉帳照片再送出");
        }

        if (!imageUrl && last5) {
          const applied = applyLast5ToProofs(
              booking.paymentProofs,
              purpose,
              last5,
          );
          const meta = {
            updatedAt: now,
            ...last5LegacyMeta(purpose, last5, now),
          };
          if (applied.updated) {
            meta.paymentProofs = applied.proofs;
          }
          LEGACY_IMAGE_FIELDS.forEach((key) => {
            delete meta[key];
          });
          transaction.update(bookingRef, meta);
          return {ok: true, purpose, last5, proofUpdated: applied.updated};
        }
        if (!imageUrl || !storagePath) {
          throw new HttpsError("invalid-argument", "缺少照片資料");
        }

        const proofId = normalizeString(data.proofId) ||
          `${purpose}_${Date.now()}_${Math.random().toString(36).slice(2, 10)}`;
        const proofs = Array.isArray(booking.paymentProofs) ? booking.paymentProofs : [];
        if (proofs.some((proof) => proof && proof.proofId === proofId &&
            proof.storagePath === storagePath && proof.purpose === purpose)) {
          return {ok: true, proofId, imageUrl, storagePath, purpose};
        }
        const submittedAt = admin.firestore.Timestamp.now();
        const record = buildPaymentProofRecord({
          proofId,
          imageUrl,
          storagePath,
          purpose,
          amount,
          last5,
          submittedAt,
          submittedBy: uid,
        });
        const update = {
          paymentProofs: isInitialProof(purpose) ? [...reviseInitialProofs(proofs, purpose, proofId), record] : admin.firestore.FieldValue.arrayUnion(record),
          updatedAt: now,
        };
        if (isInitialProof(purpose)) {
          update.depositStatus = "pending_review";
          update.paymentProofCorrectionReason = "";
          update.depositSubmittedAt = now;
          if (last5) {
            update.transferLast5 = last5;
          }
        }
        if (purpose === "balance") {
          update.settlementTopUpStatus = "pending_review";
          update.settlementTopUpSubmittedAt = now;
          if (last5) {
            update.settlementTopUpTransferLast5 = last5;
          }
        }
        LEGACY_IMAGE_FIELDS.forEach((key) => {
          delete update[key];
        });
        transaction.update(bookingRef, update);
        return {ok: true, proofId, imageUrl, storagePath, purpose};
      });
    },
);
