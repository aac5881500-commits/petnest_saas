/* eslint-disable require-jsdoc, max-len */
const assert = require("node:assert/strict");
const {test} = require("node:test");
const Module = require("node:module");

function fixture() {
  const docs = new Map([["bookings/b1", {
    shopId: "s1", status: "checked_in",
    medication: {tasks: [{id: "m0", scheduledAt: "2026-12-01T10:00:00+08:00", actualAt: "2026-12-01T10:00:00+08:00"}]},
  }]]);
  const files = new Map();
  const collection = (name) => ({doc: (id) => ({
    path: name + "/" + id,
    get: async () => ({exists: docs.has(name + "/" + id), data: () => docs.get(name + "/" + id)}),
  })});
  const db = {collection, async runTransaction(run) {
    const writes = [];
    const result = await run({
      get: (ref) => ref.get(),
      set: (ref, data) => writes.push(() => docs.set(ref.path, data)),
      update: (ref, data) => writes.push(() => docs.set(ref.path, {...docs.get(ref.path), ...data})),
    });
    for (const write of writes) write();
    return result;
  }};
  const firestore = Object.assign(() => db, {
    Timestamp: {fromDate: (value) => value},
    FieldValue: {serverTimestamp: () => "server"},
  });
  const admin = {firestore, storage: () => ({bucket: () => ({
    name: "bucket", file: (path) => ({
      save: async (bytes) => files.set(path, bytes),
      delete: async () => files.delete(path),
    }),
  })})};
  const load = Module._load;
  const target = require.resolve("./upload_booking_care_task_photo");
  delete require.cache[target];
  Module._load = function(name, ...args) {
    if (name === "firebase-admin") return admin;
    if (name === "../platform/inspection_write_guard") return {
      onCall: (_, handler) => handler,
      HttpsError: class extends Error { constructor(code, message) { super(message); this.code = code; } },
    };
    if (name === "../daycare/daycare_utils") return {
      hasShopPermission: async (shopId, uid) => shopId === "s1" && uid === "staff",
    };
    if (name === "./daily_care_expiry") return {computeExpiresAt: () => null, isDaycare: () => false};
    return load.call(this, name, ...args);
  };
  let handler;
  try {
    handler = require(target).uploadBookingCareTaskPhoto;
  } finally {
    Module._load = load;
  }
  const image = Buffer.from([255, 216, 255, 255, 217]).toString("base64");
  return {docs, files, send: (data = {}, uid = "staff") => handler({
    auth: {uid}, data: {bookingId: "b1", taskId: "m0", kind: "medication", image, ...data},
  })};
}

test("一筆用藥只能留一張照片，且連結預覽及下載相簿", async () => {
  const f = fixture();
  const first = await f.send();
  assert.deepEqual(await f.send(), first);
  assert.equal(f.files.size, 1);
  const photo = f.docs.get("daily_care_photos/" + first.photoId);
  const download = f.docs.get("daily_care_photo_downloads/" + first.photoId);
  assert.equal(photo.taskKey, "medication:m0");
  assert.equal(photo.sessionName, "10:00 用藥");
  assert.equal(photo.downloadStoragePath, download.downloadStoragePath);
  assert.equal(f.docs.get("bookings/b1").careTaskPhotos["medication:m0"], first.photoId);
});

test("拒絕未授權、未記錄和已完成訂單的照片", async () => {
  const f = fixture();
  await assert.rejects(f.send({}, "guest"), {code: "permission-denied"});
  await assert.rejects(f.send({taskId: "m1"}), {code: "failed-precondition"});
  f.docs.get("bookings/b1").status = "completed";
  await assert.rejects(f.send(), {code: "failed-precondition"});
  assert.equal(f.files.size, 0);
});
