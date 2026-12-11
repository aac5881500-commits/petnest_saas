/* eslint-disable max-len, require-jsdoc */
"use strict";
const {taipeiDateKey} = require("../daycare/daycare_utils");
const {stayReleaseDateKeys, readBookingAutoCleaning, autoCleaningAfterCheckout} = require("../daycare/daycare_occupancy");

// Keep the booked price/dates intact; release only the departing order's future rows.
function stayCheckoutCalendarPlan(booking, shop, now) {
  const actualKey = taipeiDateKey(booking.checkOutAt || booking.checkedOutAt || now);
  const snapshot = readBookingAutoCleaning(booking);
  const autoCleaning = snapshot == null ? autoCleaningAfterCheckout(shop) : snapshot;
  const keys = [...new Set([...stayReleaseDateKeys(booking.startDate, booking.endDate), actualKey])].filter(Boolean).sort();
  return {actualKey, autoCleaning, keys: keys.filter((key) => key >= actualKey)};
}
function stayCheckoutCalendarAction(plan, key, row, bookingId) {
  const exists = row != null;
  const owner = String(row && row.bookingId || "");
  const status = String(row && row.status || "");
  // A completed cleaning leaves an explicit available row without an owner.
  if (exists && !owner && status === "available") {
    return key === plan.actualKey && plan.autoCleaning ? "cleaning" : "keep";
  }
  if (exists && owner !== bookingId) {
    return key === plan.actualKey && plan.autoCleaning ? "conflict" : "keep";
  }
  if (exists && !["booked", "checked_in", "occupied", "occupied_stay", "checkout_cleaning"].includes(status)) return "keep";
  if (key === plan.actualKey && plan.autoCleaning) return "cleaning";
  return exists ? "delete" : "keep";
}
module.exports = {stayCheckoutCalendarPlan, stayCheckoutCalendarAction};
