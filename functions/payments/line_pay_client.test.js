"use strict";
const test = require("node:test"),
  assert = require("node:assert/strict"),
  crypto = require("node:crypto");
const {
  makeClient,
  parseResponse,
  paymentUrl,
  capturedInfo,
} = require("./line_pay_client");
test("LINE Pay 19位交易編號在JSON解析前保留字串", () => {
  assert.equal(
    parseResponse('{"info":{"transactionId":2023042201206549310}}').info
      .transactionId,
    "2023042201206549310",
  );
});
test("使用官方HMAC規則，secret不放body或URL；僅呼叫對應環境", async () => {
  const c = {
    channelId: "12345",
    channelSecret: "private-test-secret",
    environment: "sandbox",
  };
  let sent;
  const call = makeClient(async (url, options) => {
    sent = { url, ...options };
    return { ok: true, text: async () => '{"returnCode":"0000"}' };
  });
  await call(c, "POST", "/v4/payments/request", {
    amount: 100,
    currency: "TWD",
  });
  const nonce = sent.headers["X-LINE-Authorization-Nonce"];
  assert.equal(
    sent.headers["X-LINE-Authorization"],
    crypto
      .createHmac("sha256", c.channelSecret)
      .update(c.channelSecret + "/v4/payments/request" + sent.body + nonce)
      .digest("base64"),
  );
  assert.equal(sent.url, "https://sandbox-api-pay.line.me/v4/payments/request");
  assert.ok(!sent.body.includes(c.channelSecret));
  await call(
    c,
    "GET",
    "/v4/payments",
    null,
    "transactionId=1234567890123456789",
  );
  assert.equal(
    sent.headers["X-LINE-Authorization"],
    crypto
      .createHmac("sha256", c.channelSecret)
      .update(
        c.channelSecret +
          "/v4/payments" +
          "transactionId=1234567890123456789" +
          sent.headers["X-LINE-Authorization-Nonce"],
      )
      .digest("base64"),
  );
  assert.equal(sent.body, undefined);
});
test("付款URL只允許正確環境的LINE官方HTTPS網域", () => {
  assert.equal(
    new URL(
      paymentUrl(
        "https://sandbox-web-pay.line.me/web/payment/wait?a=1",
        "sandbox",
      ),
    ).hostname,
    "sandbox-web-pay.line.me",
  );
  for (const bad of [
    "https://evil.example",
    "https://sandbox-web-pay.line.me.evil.example",
    "http://sandbox-web-pay.line.me",
    "https://user@sandbox-web-pay.line.me",
    "https://web-pay.line.me",
  ]) {
    assert.throws(() => paymentUrl(bad, "sandbox"));
  }
});
test("確認結果須核對訂單、字串交易編號、金額，查單須TWD且已付款", () => {
  const p = {
    merchantTradeNo: "order",
    gatewayTradeNo: "2023042201206549310",
    amount: 100,
  };
  const info = {
    orderId: "order",
    transactionId: p.gatewayTradeNo,
    payInfo: [{ amount: 90 }, { amount: 10 }],
  };
  assert.ok(capturedInfo({ returnCode: "0000", info }, p));
  for (const overrides of [
    { orderId: "wrong" },
    { transactionId: "2023042201206549311" },
    { payInfo: [{ amount: 1 }] },
  ])
    assert.equal(
      capturedInfo({ returnCode: "0000", info: { ...info, ...overrides } }, p),
      null,
    );
  assert.equal(
    capturedInfo(
      {
        returnCode: "0000",
        info: [{ ...info, currency: "TWD", transactionType: "AUTHORIZATION" }],
      },
      p,
      true,
    ),
    null,
  );
  assert.ok(
    capturedInfo(
      {
        returnCode: "0000",
        info: [{ ...info, currency: "TWD", transactionType: "PAYMENT" }],
      },
      p,
      true,
    ),
  );
});
test("上游錯誤不可回傳secret、headers或完整回應", async () => {
  const call = makeClient(async () => {
    throw Error("private-secret in response");
  });
  await assert.rejects(
    call(
      {
        channelId: "1",
        channelSecret: "private-secret",
        environment: "sandbox",
      },
      "POST",
      "/v4/payments/request",
      {},
    ),
    (e) => e.code === "unavailable" && !e.message.includes("private-secret"),
  );
});
