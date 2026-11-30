"use strict";

/**
 * Sum accommodation add-ons; medication is priced separately.
 * @param {Array<Object>} addons booking add-ons
 * @return {number} total extra-service amount
 */
function stayCampaignExtraAmount(addons) {
  const list = Array.isArray(addons) ? addons : [];
  const money = (value) => {
    const number = Number(value);
    return Number.isFinite(number) ? Math.max(0, Math.round(number)) : 0;
  };
  return list.reduce((sum, item) => {
    if (!item || typeof item !== "object") return sum;
    const amount = item.amount != null ? money(item.amount) :
      item.total != null ? money(item.total) :
        money(item.price) * (item.count != null ? money(item.count) : 1);
    return sum + amount;
  }, 0);
}

module.exports = {stayCampaignExtraAmount};
