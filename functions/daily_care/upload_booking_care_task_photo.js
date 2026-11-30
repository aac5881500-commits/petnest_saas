/* eslint-disable require-jsdoc, max-len */
const admin = require("firebase-admin");
const {createHash, randomUUID} = require("node:crypto");
const {onCall, HttpsError} = require("../platform/inspection_write_guard");
const {hasShopPermission} = require("../daycare/daycare_utils");
const {serviceTasks, canRecord} = require("../care/service_tasks");
const {computeExpiresAt, isDaycare} = require("./daily_care_expiry");

function check(value, code, message) {
  if (!value) throw new HttpsError(code, message);
}

function recordedTask(booking, kind, taskId) {
  if (kind === "medication") {
    const task = (booking.medication?.tasks || []).find((item) => item.id === taskId);
    return task?.actualAt ? {scheduledAt: task.scheduledAt, label: "用藥"} : null;
  }
  const task = serviceTasks(booking).find((item) => item.id === taskId);
  return task?.record ? {scheduledAt: task.scheduledAt, label: task.title || "專屬服務"} : null;
}

exports.uploadBookingCareTaskPhoto = onCall({region: "asia-east1"}, async (req) => {
  check(req.auth, "unauthenticated", "請先登入");
  const {bookingId, taskId, kind, image} = req.data || {};
  check(typeof bookingId === "string" && /^[A-Za-z0-9_-]{1,128}$/.test(bookingId) &&
    typeof taskId === "string" && taskId.length > 0 && taskId.length <= 1200 &&
    ["medication", "service"].includes(kind), "invalid-argument", "照護紀錄不正確");
  check(typeof image === "string" && image.length <= 4 * Math.ceil(1024 * 1024 / 3) &&
    /^[A-Za-z0-9+/]+={0,2}$/.test(image), "invalid-argument", "照片須為 1 MB 以下 JPG");
  const bytes = Buffer.from(image, "base64");
  check(bytes.length >= 5 && bytes.length <= 1024 * 1024 &&
    bytes[0] === 255 && bytes[1] === 216 && bytes[2] === 255 &&
    bytes.at(-2) === 255 && bytes.at(-1) === 217,
  "invalid-argument", "照片須為 1 MB 以下 JPG");
  const db = admin.firestore();
  const bookingRef = db.collection("bookings").doc(bookingId);
  const initial = (await bookingRef.get()).data();
  check(initial, "not-found", "找不到訂單");
  const shopId = initial.shopId;
  check(typeof shopId === "string" && /^[A-Za-z0-9_-]+$/.test(shopId) &&
    await hasShopPermission(shopId, req.auth.uid, "manage_bookings"),
  "permission-denied", "沒有照護執行權限");
  const taskKey = kind + ":" + taskId;
  const photoId = "task_" + createHash("sha256").update(JSON.stringify([bookingId, taskKey])).digest("hex");
  const photoRef = db.collection("daily_care_photos").doc(photoId);
  if ((await photoRef.get()).exists) return {ok: true, photoId};
  check(canRecord(initial), "failed-precondition", "僅入住中且未結算可上傳");
  const task = recordedTask(initial, kind, taskId);
  check(task, "failed-precondition", "請先儲存這筆照護結果");
  const scheduled = new Date(task.scheduledAt);
  check(Number.isFinite(scheduled.getTime()), "failed-precondition", "照護時段不正確");
  const taipei = new Date(scheduled.getTime() + 8 * 3600000).toISOString();
  const dateKey = taipei.slice(0, 10).replace(/-/g, "");
  const token = randomUUID();
  const path = ["daily_care_photos", shopId, bookingId, "task", dateKey, randomUUID(), photoId, "download.jpg"].join("/");
  const bucket = admin.storage().bucket();
  const file = bucket.file(path);
  const previewUrl = "https://firebasestorage.googleapis.com/v0/b/" +
    encodeURIComponent(bucket.name) + "/o/" + encodeURIComponent(path) + "?alt=media&token=" + token;
  let referenced = false;
  try {
    await file.save(bytes, {resumable: false, metadata: {
      contentType: "image/jpeg",
      cacheControl: "private, max-age=0",
      metadata: {firebaseStorageDownloadTokens: token},
    }});
    referenced = await db.runTransaction(async (tx) => {
      const current = (await tx.get(bookingRef)).data();
      const existing = await tx.get(photoRef);
      if (existing.exists) return false;
      check(current?.shopId === shopId && canRecord(current) && recordedTask(current, kind, taskId),
          "failed-precondition", "照護紀錄已變更或訂單已鎖定");
      const expires = computeExpiresAt(current);
      const expiresAt = expires ? admin.firestore.Timestamp.fromDate(expires) : null;
      const createdAt = admin.firestore.FieldValue.serverTimestamp();
      tx.set(photoRef, {
        shopId, bookingId, bookingKind: isDaycare(current) ? "daycare" : "accommodation",
        roomId: "task", roomName: current.roomName || "", taskKey,
        recordDate: admin.firestore.Timestamp.fromDate(new Date(taipei.slice(0, 10) + "T00:00:00Z")),
        dateKey, sessionIndex: -1, sessionName: taipei.slice(11, 16) + " " + task.label,
        previewUrl, previewStoragePath: "", downloadStoragePath: path,
        previewBytes: bytes.length, uploadedByUid: req.auth.uid,
        published: true, expiresAt, createdAt,
      });
      tx.set(db.collection("daily_care_photo_downloads").doc(photoId), {
        shopId, bookingId, photoId, downloadStoragePath: path,
        downloadBytes: bytes.length, published: true, expiresAt, createdAt,
      });
      tx.update(bookingRef, {
        careTaskPhotos: {...(current.careTaskPhotos || {}), [taskKey]: photoId},
      });
      return true;
    });
  } catch (error) {
    // An ambiguous commit must not remove a photo that was successfully linked.
    const saved = await photoRef.get().catch(() => null);
    if (saved?.data()?.downloadStoragePath === path) return {ok: true, photoId};
    if (saved) await file.delete({ignoreNotFound: true}).catch(() => {});
    throw error;
  }
  if (!referenced) await file.delete({ignoreNotFound: true}).catch(() => {});
  return {ok: true, photoId};
});
