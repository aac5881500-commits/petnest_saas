/* eslint-disable require-jsdoc, max-len */
const MAX_WINDOW_MS = 2 * 60 * 60 * 1000;
function validWindow(raw, bookingId, booking, now) {
  if (!raw || raw.enabled !== true || raw.bookingId !== bookingId || raw.shopId !== booking.shopId || raw.bookingCode !== booking.bookingCode || raw.syncCustomer !== true) return null;
  const from = Date.parse(raw.startedAt);
  if (raw.mode === "permanent") {
    const allowed = {qcxaDmx9Qdn3W75LvGIP: "SHOP0017-B000016", n5Dcti3ly2f9X3vi8LuQ: "SHOP0017-B000032"};
    if (!allowed[bookingId] || booking.shopId !== "SHOP0017" || booking.bookingCode !== allowed[bookingId] || !Number.isFinite(from) || now < from) return null;
    return {mode: "permanent", startedAt: raw.startedAt, expiresAt: null, bookingId, bookingCode: raw.bookingCode};
  }
  const until = Date.parse(raw.expiresAt);
  if (!Number.isFinite(from) || !Number.isFinite(until) || until <= from || until - from > MAX_WINDOW_MS || now < from || now >= until) return null;
  return {startedAt: raw.startedAt, expiresAt: raw.expiresAt, bookingId, bookingCode: raw.bookingCode};
}
async function readWindow(tx, db, bookingId, booking, now) {
  const snap = await tx.get(db.collection("internal_booking_time_tests").doc(bookingId));
  return validWindow(snap.exists ? snap.data() : null, bookingId, booking, now);
}
function careEntryPolicy(booking) {
  const raw = booking && booking.careEntryPolicy || {};
  return {
    medicationOneHour: true,
    serviceOneHour: true,
    dailyReportSameDay: raw.dailyReportSameDay !== false,
  };
}
function dailyReportDateAllowed(booking, dateKey, now = Date.now()) {
  if (!careEntryPolicy(booking).dailyReportSameDay) return true;
  const today = new Date(now + 8 * 3600000).toISOString().slice(0, 10).replace(/-/g, "");
  const day = String(dateKey).replace(/[-/]/g, "");
  return /^\d{8}$/.test(day) && day <= today;
}
module.exports = {validWindow, readWindow, careEntryPolicy, dailyReportDateAllowed};
