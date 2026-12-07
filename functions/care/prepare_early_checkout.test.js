const {test} = require("node:test");
const assert = require("node:assert/strict");
const {prepareEarlyCheckout} = require("./prepare_early_checkout");
const now = Date.parse("2026-12-05T12:00:00Z");
function booking() {
  return {totalPrice: 3500, paidAmount: 3500, status: "checked_in", medication: {
    state: "confirmed", revision: 3, history: [], tasks: [
      {id: "past", scheduledAt: "2026-12-05T09:00:00Z", result: "pending", medicineIds: ["m"]},
      {id: "future", scheduledAt: "2026-12-06T09:00:00Z", result: "pending", medicineIds: ["m"]},
      {id: "done", scheduledAt: "2026-12-06T09:00:00Z", result: "done", finished: true, medicineIds: ["m"]},
      {id: "part", scheduledAt: "2026-12-06T09:00:00Z", result: "partial", medicineResults: {m: "done"}},
    ]}, pets: [{petId: "p", name: "Cat"}], addons: [{type: "daily_timed", name: "Play", selections: [
      {petId: "p", petName: "Cat", dates: [{date: "2026-12-06", slotIds: ["a"], slotLabels: ["21:00"]}]},
    ]}]};
}
test("only future unrecorded tasks skipped; prices and existing results preserved; retry idempotent", () => {
  const b = booking(); const before = structuredClone(b);
  const r = prepareEarlyCheckout(b, now, "owner", "Owner");
  assert.deepEqual(b, before);
  assert.deepEqual(r.medicationIds, ["future"]); assert.equal(r.serviceIds.length, 1);
  assert.equal(r.patch.totalPrice, undefined); assert.equal(r.patch.paidAmount, undefined);
  assert.equal(r.patch.medication.tasks[0].result, "pending");
  assert.equal(r.patch.medication.tasks[1].result, "skipped");
  assert.equal(r.patch.medication.tasks[1].actualAt, new Date(now).toISOString());
  assert.equal(r.patch.medication.tasks[2].result, "done");
  assert.equal(r.patch.medication.tasks[3].result, "partial");
  const retry = prepareEarlyCheckout({...b, ...r.patch}, now, "owner", "Owner");
  assert.equal(retry.medicationIds.length + retry.serviceIds.length, 0);
});
test("service-only and finalized medication preserve existing records", () => {
  const b = booking(); delete b.medication;
  assert.equal(prepareEarlyCheckout(b, now, "u", "N").serviceIds.length, 1);
  b.medication = {...booking().medication, finalized: true};
  assert.equal(prepareEarlyCheckout(b, now, "u", "N").patch.medication, undefined);
});
