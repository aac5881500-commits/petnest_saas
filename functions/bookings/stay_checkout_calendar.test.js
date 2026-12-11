/* eslint-disable max-len, require-jsdoc */
const test = require("node:test");
const assert = require("node:assert/strict");
const {stayCheckoutCalendarPlan, stayCheckoutCalendarAction} = require("./stay_checkout_calendar");
const booking = {roomId: "A01", startDate: "2026-12-07", endDate: "2026-12-11", autoCleaningAfterCheckout: true};
for (const day of ["08", "09"]) {
  test(`early checkout on Dec ${day} moves cleaning to actual Taipei day`, ()=>{
    const plan=stayCheckoutCalendarPlan(booking, {}, new Date(`2026-12-${day}T02:00:00Z`));
    assert.equal(plan.actualKey, `2026-12-${day}`);
    assert.equal(plan.keys[0], plan.actualKey);
    assert.equal(stayCheckoutCalendarAction(plan, plan.actualKey, {status: "booked", bookingId: "b"}, "b"), "cleaning");
    assert.equal(stayCheckoutCalendarAction(plan, "2026-12-11", {status: "checkout_cleaning", bookingId: "b"}, "b"), "delete");
    assert.equal(stayCheckoutCalendarAction(plan, "2026-12-10", {status: "booked", bookingId: "b"}, "b"), "delete");
  });
}
test("normal checkout converts owned checkout hold and disabled auto-cleaning does not create cleaning", ()=>{
  const normal=stayCheckoutCalendarPlan(booking, {}, new Date("2026-12-11T01:00:00Z"));
  assert.equal(stayCheckoutCalendarAction(normal, "2026-12-11", {status: "checkout_cleaning", bookingId: "b"}, "b"), "cleaning");
  const off=stayCheckoutCalendarPlan({...booking, autoCleaningAfterCheckout: false}, {}, new Date("2026-12-08T02:00:00Z"));
  assert.equal(stayCheckoutCalendarAction(off, off.actualKey, {status: "booked", bookingId: "b"}, "b"), "delete");
  assert.equal(stayCheckoutCalendarAction(off, "2026-12-11", null, "b"), "keep");
});
test("never overwrites another booking, manual room state, or existing cleaning", ()=>{
  const plan=stayCheckoutCalendarPlan(booking, {}, new Date("2026-12-08T02:00:00Z"));
  assert.equal(stayCheckoutCalendarAction(plan, "2026-12-08", {status: "booked", bookingId: "other"}, "b"), "conflict");
  assert.equal(stayCheckoutCalendarAction(plan, "2026-12-10", {status: "booked", bookingId: "other"}, "b"), "keep");
  assert.equal(stayCheckoutCalendarAction(plan, "2026-12-09", {status: "maintenance", bookingId: "b"}, "b"), "keep");
  assert.equal(stayCheckoutCalendarAction(plan, "2026-12-08", {status: "cleaning", bookingId: "b"}, "b"), "keep");
});
test("repeated settlement uses original actual departure, not new clock or changed shop setting", ()=>{
  const plan=stayCheckoutCalendarPlan({...booking, checkOutAt: new Date("2026-12-08T17:00:00Z")}, {housekeepingSetting: {autoCleaningAfterCheckout: false}}, new Date("2026-12-10T02:00:00Z"));
  assert.equal(plan.actualKey, "2026-12-09"); assert.equal(plan.autoCleaning, true);
});
test("missing room-calendar checkout row can start cleaning on actual day", ()=>{
  const plan=stayCheckoutCalendarPlan(booking, {}, new Date("2026-12-08T02:00:00Z"));
  assert.equal(stayCheckoutCalendarAction(plan, plan.actualKey, null, "b"), "cleaning");
});

test("released available room is not an occupancy conflict", ()=>{
  const p={actualKey: "2026-12-08", autoCleaning: true};
  assert.equal(stayCheckoutCalendarAction(p, p.actualKey, {status: "available"}, "b"), "cleaning");
  assert.equal(stayCheckoutCalendarAction({...p, autoCleaning: false}, p.actualKey, {status: "available"}, "b"), "keep");
  assert.equal(stayCheckoutCalendarAction(p, p.actualKey, {status: "maintenance"}, "b"), "conflict");
  assert.equal(stayCheckoutCalendarAction(p, p.actualKey, {status: "available", bookingId: "other"}, "b"), "conflict");
});
