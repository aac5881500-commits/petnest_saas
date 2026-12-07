// Payment evidence must remain linked to a shop-reviewed cancellation.
function cancellationNeedsShopContact(booking) {
  return ["pending", "pending_review", "confirmed"]
      .includes(String(booking.depositStatus || "").trim()) ||
    booking.depositPaid === true ||
    Number(booking.paidAmount || 0) > 0 ||
    Number(booking.paymentPaidAmount || 0) > 0 ||
    booking.depositSubmittedAt != null ||
    (Array.isArray(booking.paymentProofs) && booking.paymentProofs.length > 0) ||
    String(booking.transferImageUrl || "").trim() !== "" ||
    String(booking.transferImagePath || "").trim() !== "";
}
module.exports = {cancellationNeedsShopContact};
