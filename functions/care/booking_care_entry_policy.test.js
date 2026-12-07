/* eslint-disable require-jsdoc, max-len */
const {test}=require("node:test"); const assert=require("node:assert/strict");
const fs=require("node:fs"); const vm=require("node:vm");
const {careEntryPolicy, dailyReportDateAllowed}=require("../platform/booking_time_test");
test("defaults are strict, overrides are per-order and malformed flags fail closed", ()=>{
  assert.deepEqual(careEntryPolicy({}), {medicationOneHour: true, serviceOneHour: true, dailyReportSameDay: true});
  assert.equal(careEntryPolicy({careEntryPolicy: {medicationOneHour: false}}).medicationOneHour, true);
  assert.equal(careEntryPolicy({}).medicationOneHour, true);
  assert.equal(careEntryPolicy({careEntryPolicy: {medicationOneHour: "false"}}).medicationOneHour, true);
});
test("daily report follows Taipei midnight and independent date override", ()=>{
  const before=Date.parse("2026-12-01T15:59:59Z"); const after=before+1000;
  assert.equal(dailyReportDateAllowed({}, "20261201", before), true);
  assert.equal(dailyReportDateAllowed({}, "20261202", before), false);
  assert.equal(dailyReportDateAllowed({}, "20261202", after), true);
  assert.equal(dailyReportDateAllowed({}, "20261201", after), true);
  assert.equal(dailyReportDateAllowed({careEntryPolicy: {dailyReportSameDay: true}}, "20261201", after), true);
  assert.equal(dailyReportDateAllowed({}, "20261203", after), false);
  assert.equal(dailyReportDateAllowed({careEntryPolicy: {dailyReportSameDay: false}}, "2026-12-01", after), true);
});
function fixture() {
  const docs={"bookings/b": {shopId: "s", userId: "c", status: "checked_in"}, "bookings/other": {shopId: "other", status: "checked_in"}, "shops/s": {ownerUid: "owner"}, "shops/other": {ownerUid: "otherOwner"}};
  const ref=(path)=>({path, get: async ()=>({exists: !!docs[path], data: ()=>docs[path]}), collection: (n)=>({doc: (id)=>ref(`${path}/${n}/${id}`)})});
  const db={collection: (n)=>({doc: (id)=>ref(`${n}/${id}`)}), runTransaction: async (fn)=>{
    const writes=[]; const r=await fn({get: (r)=>r.get(), set: (r, p)=>writes.push(()=>docs[r.path]=p), update: (r, p)=>writes.push(()=>Object.assign(docs[r.path], p))}); writes.forEach((f)=>f()); return r;
  }};
  const firestore=()=>db; firestore.FieldValue={serverTimestamp: ()=> "server-now"};
  class HttpsError extends Error {
    constructor(code, message) {
      super(message); this.code=code;
    }
  }
  const exports={}; vm.runInNewContext(fs.readFileSync(require.resolve("./booking_care_entry_policy"), "utf8"), {exports, require: (name)=>{
    if (name==="firebase-admin") return {firestore};
    if (name.includes("inspection_write_guard")) return {onCall: (_, h)=>h, HttpsError};
    if (name.includes("daycare_utils")) return {isRootAdmin: ()=>false, getShopMember: async (shop, uid)=>uid==="owner"&&shop==="s"?{role: "owner", active: true}:uid==="staff"?{role: "staff"}:null};
    if (name.includes("booking_time_test")) return require("../platform/booking_time_test");
    throw Error(name);
  }});
  const call=(uid="owner", extra={})=>exports.saveBookingCareEntryPolicy({auth: uid?{uid}:null, data: {bookingId: "b", expectedRevision: 0, policy: {medicationOneHour: false, serviceOneHour: true, dailyReportSameDay: false}, ...extra}});
  return {docs, call};
}
test("owner saves only one order, revision increments and audit records both sides", async ()=>{
  const f=fixture(); await f.call(); assert.equal(f.docs["bookings/b"].careEntryPolicy.revision, 1); assert.equal(f.docs["bookings/b"].careEntryPolicy.medicationOneHour, true); assert.equal(f.docs["bookings/other"].careEntryPolicy, undefined); assert.equal(f.docs["bookings/b/careEntryPolicyHistory/1"].before.medicationOneHour, true);
  await assert.rejects(f.call(), {code: "aborted"});
});
test("unauthenticated customer staff and foreign owner cannot change policy", async ()=>{
  for (const uid of [null, "c", "staff", "otherOwner"]) {
    const f=fixture(); await assert.rejects(f.call(uid), {code: uid?"permission-denied":"unauthenticated"}); assert.equal(f.docs["bookings/b"].careEntryPolicy, undefined);
  }
});
test("invalid settings and closed orders remain denied", async ()=>{
  const f=fixture(); await assert.rejects(f.call("owner", {policy: {medicationOneHour: "false"}}), {code: "invalid-argument"});
  for (const fields of [{status: "checked_out"}, {settlementConfirmed: true}, {settledAt: "now"}]) {
    const g=fixture(); Object.assign(g.docs["bookings/b"], fields); await assert.rejects(g.call(), {code: "failed-precondition"});
  }
});
