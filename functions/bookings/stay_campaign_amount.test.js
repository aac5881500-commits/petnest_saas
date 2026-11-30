"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const {stayCampaignExtraAmount} = require("./stay_campaign_amount");
const {quoteAccommodationCampaign} = require("../daycare/discount_campaign");

test("actual QA order includes all 1200 add-ons in total discount", () => {
  const extraServiceAmount = stayCampaignExtraAmount([
    {type: "time", price: 200},
    {type: "value", price: 100},
    {type: "custom", price: 200, count: 1, total: 200},
    {type: "dailyTimed", price: 50, count: 2, total: 100},
    {type: "dailyCare", price: 300, count: 2, amount: 600, total: 600},
  ]);
  assert.equal(extraServiceAmount, 1200);
  const quote = quoteAccommodationCampaign({
    id: "qa", enabled: true, type: "minimumAmount", minimumAmount: 1000,
    applyTarget: "total", valueType: "percent", discountValue: 10,
  }, {
    checkInDate: "2026-11-24", checkOutDate: "2026-11-26",
    roomAmount: 1600, petAmount: 0, extraServiceAmount,
  }, new Date("2026-11-24T10:00:00Z"));
  assert.ok(quote);
  assert.equal(quote.discountAmount, 280);
  assert.equal(1600 + extraServiceAmount - quote.discountAmount + 100, 2620);
});

test("handles absent, invalid and zero-priced add-ons without double counting", () => {
  assert.equal(stayCampaignExtraAmount(null), 0);
  assert.equal(stayCampaignExtraAmount([null, {price: -5}, {price: "bad"},
    {price: 200, count: 0}, {price: 50, count: 3},
    {amount: 0, total: 500}, {total: 40, price: 500}]), 190);
});


test("reward preview uses discounted stay plus medicine, not original gross", () => {
  const {computeEarnPoints} = require("../points/booking_points");
  const setting = {enabled: true, amountPerPoint: 100};
  const booking = {originalTotal: 2800, quotedTotalPrice: 2520,
    totalPrice: 2620, paidAmount: 0,
    medication: {state: "requested", advanceAmount: 100}};
  assert.equal(computeEarnPoints(setting, booking,
      {isAppMember: true, preview: true}), 26);
  assert.equal(computeEarnPoints(setting,
      {...booking, quotedTotalPrice: 2640, totalPrice: 2740},
      {isAppMember: true, preview: true}), 27);
});
