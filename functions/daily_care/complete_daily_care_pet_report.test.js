const {test} = require("node:test");
const assert = require("node:assert/strict");
const Module = require("node:module");
const docs = new Map();
const stamp = () => new Date();
const ref = (path) => ({
  path,
  get: async () => ({exists: docs.has(path), data: () => docs.get(path)}),
  where: () => ({get: async () => ({docs: []})}),
  doc: (id) => ref(path + "/" + id),
  collection: (name) => ref(path + "/" + name),
});
const firestore = Object.assign(() => ({
  collection: ref,
  runTransaction: async (run) => {
    const writes = [];
    const result = await run({
      get: async (r) => ({exists: docs.has(r.path), data: () => docs.get(r.path)}),
      set: (r, payload, options) => writes.push([r, payload, options]),
    });
    for (const [r, payload, options] of writes) {
      docs.set(r.path, options?.merge ? {...docs.get(r.path), ...payload} : payload);
    }
    return result;
  },
}), {Timestamp: {fromDate: (date) => date}, FieldValue: {serverTimestamp: stamp}});

const load = Module._load;
Module._load = function(name, parent, main) {
  if (name === "firebase-admin") return {firestore};
  if (name === "../platform/inspection_write_guard") return {
    onCall: (_, handler) => handler,
    HttpsError: class extends Error {
      constructor(code, message) { super(message); this.code = code; }
    },
  };
  if (name === "../daycare/daycare_utils") return {
    getShopMember: async (_, uid) => uid === "staff" ? {nickname: "小花", email: "staff@example.com"} : uid === "sales" ? {} : uid === "disabled" ? {status: "disabled"} : null,
    hasShopPermission: async (_, uid) => uid === "staff" || uid === "disabled",
    isRootAdmin: () => false,
    toDate: (value) => new Date(value),
    normalizeString: (v) => String(v ?? "").trim(),
    toInt: (v, fallback) => Number.isInteger(v) ? v : fallback,
  };
  return load.call(this, name, parent, main);
};
let manage; let complete;
try { const handlers = require("./complete_daily_care_report"); manage = handlers.manageDailyCarePetReport; complete = handlers.completeDailyCareReport; } finally {
  Module._load = load;
}

test("drafts stay private, publication exposes only the selected cat, session completes after both", async () => {
  const booking = {
    shopId: "s", roomId: "r", status: "checked_in", bookingKind: "accommodation",
    careEntryPolicy: {dailyReportSameDay: false},
    startDate: "2026-11-12", endDate: "2026-11-14",
    pets: [{petId: "a", name: "栗子"}, {petId: "b", name: "麻糬"}],
    dailyCareEntitlement: {enabled: true, finalReports: 1},
  };
  docs.set("shops/s", {dailyCareSetting: {journalTemplate: "storybook"}});
  docs.set("bookings/o", booking);
  const payload = {shopId: "s", roomId: "r", bookingId: "o", recordDate: "2026-11-12", sessionIndex: 0};
  const call = (data, uid = "staff") => manage({auth: {uid}, data: {...payload, ...data}});
  const draft = (petId, note) => call({mode: "draft", petId, values: {note}, revision: 0});
  assert.deepEqual((await call({mode: "read"})).pets.map((p) => p.id), ["a", "b"]);
  await assert.rejects(call({mode: "read"}, "sales"), {code: "permission-denied"});
  await assert.rejects(call({mode: "read"}, "customer"), {code: "permission-denied"});
  await assert.rejects(draft("another-order-pet", "x"), {code: "invalid-argument"});
  assert.equal((await draft("a", "栗子草稿")).revision, 1);
  assert.equal((await draft("b", "麻糬草稿")).revision, 1);
  const drafts = [...docs].find(([path]) => path.includes("staff_only"));
  const recordPath = drafts[0].split("/staff_only/")[0];
  assert.equal(docs.has(recordPath), false);
  await assert.rejects(draft("a", "stale"), {code: "aborted"});
  await call({mode: "publish", petId: "a", revision: 1, values: {note: "栗子回報"}});
  assert.equal(docs.get(recordPath).reportStatus, "partial");
  assert.equal(docs.get(recordPath).journalSnapshot.journalTemplate, "storybook");
  docs.set("shops/s", {dailyCareSetting: {journalTemplate: "changed"}});
  assert.deepEqual(Object.keys(docs.get(recordPath).petReports), ["a"]);
  assert.equal(docs.get(drafts[0]).drafts.b.values.note, "麻糬草稿");
  assert.equal((await call({mode: "publish", petId: "a", revision: 1})).published, true);
  await call({mode: "publish", petId: "b", revision: 1, values: {note: "麻糬回報"}});
  assert.equal(docs.get(recordPath).reportStatus, "completed");
  assert.equal(docs.get(recordPath).journalSnapshot.journalTemplate, "storybook");
  assert.deepEqual(docs.get(drafts[0]).drafts, {});
  docs.set("bookings/o", {...booking, settlementConfirmed: true});
  await assert.rejects(draft("a", "locked"), {code: "failed-precondition"});
});

test("future daily pet report is readonly by default and writable after owner override",async()=>{
 const b={shopId:"s",roomId:"r",status:"checked_in",bookingKind:"accommodation",startDate:"2099-01-01",endDate:"2099-01-03",pets:[{petId:"a",name:"小米"}],dailyCareEntitlement:{enabled:true,finalReports:1}};
 docs.set("bookings/future",b);
 const call=(mode)=>manage({auth:{uid:"staff"},data:{shopId:"s",roomId:"r",bookingId:"future",recordDate:"2099-01-01",sessionIndex:0,mode,petId:"a",values:{note:"draft"},revision:0}});
 assert.equal((await call("read")).writable,false);
 await assert.rejects(call("draft"),{code:"failed-precondition"});
 docs.set("bookings/future",{...b,careEntryPolicy:{dailyReportSameDay:false}});
 assert.equal((await call("read")).writable,true);await call("draft");
});

test("shared completion captures current layout, edits retain it, later sessions use the new layout", async () => {
  docs.set("bookings/shared", {shopId: "s", roomId: "r", status: "checked_in", startDate: "2026-11-12", endDate: "2026-11-14", careEntryPolicy: {dailyReportSameDay: false}, dailyCareEntitlement: {enabled: true, finalReports: 2}});
  const call = (sessionIndex) => complete({auth: {uid: "staff"}, data: {shopId: "s", bookingId: "shared", roomId: "r", recordDate: "2026-11-12", sessionIndex, values: {temperature: 28}, journalSnapshot: {journalTemplate: "forged"}}});
  docs.set("shops/s", {dailyCareSetting: {journalTemplate: "first"}});
  const first = await call(0);
  assert.equal(docs.get("daily_care_records/" + first.recordId).journalSnapshot.journalTemplate, "first");
  docs.set("shops/s", {dailyCareSetting: {journalTemplate: "second"}});
  await call(0);
  assert.equal(docs.get("daily_care_records/" + first.recordId).journalSnapshot.journalTemplate, "first");
  const next = await call(1);
  assert.equal(docs.get("daily_care_records/" + next.recordId).journalSnapshot.journalTemplate, "second");
});

test("missed reports stay writable until actual checkout or settlement with default policy", async () => {
  const taipei = Date.now() + 8 * 3600000;
  const yesterday = new Date(taipei - 86400000).toISOString().slice(0, 10);
  const tomorrow = new Date(taipei + 86400000).toISOString().slice(0, 10);
  const booking = {shopId: "s", roomId: "r", status: "checked_in", startDate: yesterday, endDate: tomorrow, pets: [{petId: "a", name: "小米"}], dailyCareEntitlement: {enabled: true, finalReports: 1}, careEntryPolicy: {dailyReportSameDay: true}};
  docs.set("bookings/missed-shared", booking);
  const shared = () => complete({auth: {uid: "staff"}, data: {shopId: "s", bookingId: "missed-shared", roomId: "r", recordDate: yesterday, sessionIndex: 0, values: {temperature: 28}}});
  await shared();
  for (const patch of [{status: "checked_out"}, {status: "completed"}, {settlementConfirmed: true}]) {
    docs.set("bookings/missed-shared", {...booking, ...patch});
    await assert.rejects(shared(), {code: "failed-precondition"});
  }
  docs.set("bookings/missed-pets", booking);
  const pet = (mode) => manage({auth: {uid: "staff"}, data: {shopId: "s", bookingId: "missed-pets", roomId: "r", recordDate: yesterday, sessionIndex: 0, mode, petId: "a", revision: 0, values: {note: "補填昨天"}}});
  assert.equal((await pet("read")).writable, true);
  await pet("draft");
  docs.set("bookings/missed-pets", {...booking, status: "checked_out"});
  assert.equal((await pet("read")).writable, false);
  await assert.rejects(pet("publish"), {code: "failed-precondition"});
});


test("reporter nickname is resolved by server, per pet and shared report, never from supplied name", async () => {
  const booking = {shopId: "s", roomId: "r", status: "checked_in", startDate: "2026-11-12", endDate: "2026-11-14", careEntryPolicy: {dailyReportSameDay: false}, pets: [{petId: "a", name: "小米"}], dailyCareEntitlement: {enabled: true, finalReports: 1}};
  const input = {shopId: "s", roomId: "r", recordDate: "2026-11-12", sessionIndex: 0, operatorName: "冒用名稱", values: {note: "照護正常"}};
  const auth = {uid: "staff", token: {email: "staff@example.com"}};
  docs.set("bookings/identity-shared", booking);
  const shared = await complete({auth, data: {...input, bookingId: "identity-shared"}});
  const record = docs.get("daily_care_records/" + shared.recordId);
  assert.equal(record.reporterName, "小花");
  assert.equal(record.createdByName, "小花");
  assert.equal(JSON.stringify(record).includes("staff@example.com"), false);
  assert.equal(docs.get("daily_care_records/" + shared.recordId + "/staff_only/reporter").operatorEmail, "staff@example.com");
  docs.set("bookings/identity-pet", booking);
  await manage({auth, data: {...input, bookingId: "identity-pet", mode: "publish", petId: "a", revision: 0}});
  const petRecord = [...docs.values()].find((v) => v.bookingId === "identity-pet" && v.petReports);
  assert.equal(petRecord.petReports.a.reporterName, "小花");
  for (const uid of ["sales", "customer", "disabled"]) {
    await assert.rejects(complete({auth: {uid}, data: {...input, bookingId: "identity-shared"}}), {code: "permission-denied"});
    await assert.rejects(manage({auth: {uid}, data: {...input, bookingId: "identity-pet", mode: "publish", petId: "a", revision: 0}}), {code: "permission-denied"});
  }
});
