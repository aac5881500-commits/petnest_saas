"use strict";
const test = require("node:test"),
  assert = require("node:assert/strict"),
  crypto = require("node:crypto");
const admin = require("firebase-admin");
if (process.env.FIRESTORE_EMULATOR_HOST !== "127.0.0.1:8198")
  throw Error("Isolated local emulator required");
admin.initializeApp({ projectId: "demo-petnest-linepay" });
const db = admin.firestore();
const { makeHandlers } = require("./line_pay");
const request = (uid, data) => ({ auth: { uid }, data });
async function fixture({ store = false } = {}) {
  const suffix = crypto.randomUUID().slice(0, 8),
    shopId = "LP_" + suffix,
    bookingId = "B_" + suffix,
    owner = "owner_" + suffix,
    customer = "customer_" + suffix,
    reviewer = "reviewer_" + suffix;
  await db
    .doc(`shops/${shopId}`)
    .set({ ownerUid: owner, isPublic: true, name: "local" });
  await db
    .doc(`shop_members/${shopId}_${owner}`)
    .set({ uid: owner, shopId, role: "owner" });
  await db
    .doc(`platform_users/${reviewer}`)
    .set({ enabled: true, permissions: ["review_payment_applications"] });
  await db
    .doc("platform_settings/payment")
    .set({ enabled: true, ecpayEnabled: false, linePayEnabled: true });
  if (store)
    await db.doc(`shops/${shopId}/store_orders/${bookingId}`).set({
      shopId,
      userId: customer,
      status: "pending_payment",
      paymentStatus: "unpaid",
      totalAmount: 100,
      orderCode: "STORE-LOCAL",
      items: [],
    });
  else
    await db.doc(`bookings/${bookingId}`).set({
      shopId,
      userId: customer,
      status: "pending",
      bookingCode: "LOCAL",
      paidAmount: 0,
      totalPrice: 100,
      totalPayableAmount: 100,
      depositAmount: 100,
    });
  if (store)
    await db.doc(`shops/${shopId}/store_reservations/${bookingId}`).set({
      status: "held",
      lines: [],
      expireAt: admin.firestore.Timestamp.fromMillis(Date.now() + 1800000),
    });
  const captures = new Map(),
    requests = new Map();
  let count = 0,
    confirms = 0,
    timeout = false,
    wrongAmount = false;
  const call = async (c, method, path, data, query) => {
    assert.equal(c.channelSecret, "secret-local");
    if (path === "/v4/payments/request") {
      count++;
      const tx = "202304220120654" + String(count).padStart(4, "0");
      requests.set(tx, {
        ...data,
        state: new URL(data.redirectUrls.confirmUrl).searchParams.get("state"),
      });
      return {
        returnCode: "0000",
        info: {
          transactionId: tx,
          paymentUrl: {
            web: "https://sandbox-web-pay.line.me/web/payment/wait?test=" + tx,
          },
        },
      };
    }
    if (path.endsWith("/confirm")) {
      confirms++;
      const tx = path.split("/")[3],
        r = requests.get(tx);
      assert.equal(data.amount, 100);
      const info = {
        orderId: r.orderId,
        transactionId: tx,
        currency: "TWD",
        transactionType: "PAYMENT",
        payInfo: [{ method: "CREDIT_CARD", amount: wrongAmount ? 1 : 100 }],
      };
      captures.set(tx, info);
      if (timeout) throw Error("simulated transport loss");
      return { returnCode: "0000", info };
    }
    return { returnCode: "0000", info: [...captures.values()] };
  };
  const h = makeHandlers({ db, call, projectId: "demo-petnest-linepay" });
  const data = {
    shopId,
    merchantName: "Local Shop",
    channelId: "12345",
    channelSecret: "secret-local",
    environment: "sandbox",
  };
  async function approved() {
    await h.submit(request(owner, data));
    let setting = await h.getSetting(request(owner, { shopId }));
    await h.review(
      request(reviewer, {
        shopId,
        revision: setting.revision,
        action: "approve",
      }),
    );
    await h.enable(request(owner, { shopId, enabled: true }));
  }
  const pay = {
    shopId,
    bookingId,
    paymentMethod: "line_pay",
    requestId: "req_" + suffix,
    amountType: "full",
    paymentPurpose: "full",
    amount: 1,
    ...(store ? { sourceType: "store_order", sourceId: bookingId } : {}),
  };
  function returned(p) {
    const r = requests.get(p.gatewayTradeNo || p.tradeNo);
    return {
      paymentId: p.paymentId,
      state: r.state,
      transactionId: p.gatewayTradeNo || p.tradeNo,
      orderId: r.orderId,
    };
  }
  async function payment() {
    const result = await h.create(request(customer, pay));
    const p = (await db.doc(`payments/${result.paymentId}`).get()).data();
    return { ...result, ...p, paymentId: result.paymentId };
  }
  return {
    h,
    data,
    pay,
    shopId,
    bookingId,
    owner,
    customer,
    reviewer,
    approved,
    payment,
    returned,
    stats: () => ({ count, confirms }),
    setTimeout: (v) => (timeout = v),
    setWrongAmount: (v) => (wrongAmount = v),
  };
}
test.after(async () => admin.app().delete());
test("各店資料隔離；送審→退回→重送→核准→啟用，公開資料無密鑰", async () => {
  const f = await fixture();
  await assert.rejects(
    f.h.submit(request("outsider", f.data)),
    (e) => e.code === "permission-denied",
  );
  await f.h.submit(request(f.owner, f.data));
  let s = await f.h.getSetting(request(f.owner, { shopId: f.shopId }));
  assert.equal(s.reviewStatus, "pending");
  assert.ok(!JSON.stringify(s).includes("secret-local"));
  await assert.rejects(
    f.h.create(request(f.customer, f.pay)),
    (e) => e.code === "failed-precondition",
  );
  await assert.rejects(
    f.h.review(
      request(f.owner, {
        shopId: f.shopId,
        revision: s.revision,
        action: "approve",
      }),
    ),
    (e) => e.code === "permission-denied",
  );
  await f.h.review(
    request(f.reviewer, {
      shopId: f.shopId,
      revision: s.revision,
      action: "reject",
      reason: "補件",
    }),
  );
  await f.approved();
  const stored = (await db.doc(`shops/${f.shopId}`).get()).data();
  assert.ok(!JSON.stringify(stored).includes("secret-local"));
  const p = await f.payment();
  assert.equal(p.amount, 100);
  assert.equal(f.stats().count, 1);
  assert.ok(
    !Object.keys(p).some((x) =>
      /secret|channel|card|paymentHtml|stateHash/.test(x),
    ),
  );
});
test("重送create不重複建立；同訂單重試恢復原交易；簽章返回去重入帳", async () => {
  const f = await fixture();
  await f.approved();
  const p = await f.payment();
  await f.h.create(request(f.customer, f.pay));
  assert.equal(f.stats().count, 1);
  const restored = await f.h.create(
    request(f.customer, { ...f.pay, requestId: "another" }),
  );
  assert.equal(restored.paymentId, p.paymentId);
  assert.equal(f.stats().count, 1);
  await assert.rejects(
    f.h.returned({ ...f.returned(p), state: "0".repeat(64) }),
    (e) => e.code === "permission-denied",
  );
  await assert.rejects(
    f.h.returned({ ...f.returned(p), transactionId: "9999999999999999999" }),
    (e) => e.code === "permission-denied",
  );
  await f.h.returned(f.returned(p));
  await f.h.returned(f.returned(p));
  assert.equal(
    (await db.doc(`bookings/${f.bookingId}`).get()).data().paidAmount,
    100,
  );
  assert.equal(f.stats().confirms, 1);
});
test("平台停用後店主不能自行恢復；既有交易仍用原憑證收尾", async () => {
  const f = await fixture();
  await f.approved();
  const p = await f.payment();
  const s = await f.h.getSetting(request(f.owner, { shopId: f.shopId }));
  await f.h.review(
    request(f.reviewer, {
      shopId: f.shopId,
      revision: s.revision,
      action: "suspend",
    }),
  );
  await assert.rejects(
    f.h.enable(request(f.owner, { shopId: f.shopId, enabled: true })),
    (e) => e.code === "failed-precondition",
  );
  const recovered = await f.h.create(
    request(f.customer, { ...f.pay, requestId: "resume-after-suspend" }),
  );
  assert.equal(recovered.paymentId, p.paymentId);
  const otherId = f.bookingId + "_OTHER";
  await db
    .doc(`bookings/${otherId}`)
    .set((await db.doc(`bookings/${f.bookingId}`).get()).data());
  await assert.rejects(
    f.h.create(
      request(f.customer, {
        ...f.pay,
        bookingId: otherId,
        requestId: "disabled-new",
      }),
    ),
    (e) => e.code === "failed-precondition",
  );
  assert.equal(f.stats().count, 1);
  await f.h.returned(f.returned(p));
  assert.equal(
    (await db.doc(`payments/${p.paymentId}`).get()).data().status,
    "paid",
  );
});
test("核准後切換環境需重新送審，舊交易保留原憑證版本", async () => {
  const f = await fixture();
  await f.approved();
  const p = await f.payment();
  await assert.rejects(
    f.h.submit(request(f.owner, { ...f.data, environment: "production" })),
    (e) => e.code === "failed-precondition",
  );
  await f.h.change(request(f.owner, { shopId: f.shopId }));
  await f.h.submit(request(f.owner, { ...f.data, environment: "production" }));
  assert.equal(
    (await f.h.getSetting(request(f.owner, { shopId: f.shopId }))).reviewStatus,
    "pending",
  );
  await f.h.returned(f.returned(p));
  assert.equal(
    (await db.doc(`payments/${p.paymentId}`).get()).data().environment,
    "sandbox",
  );
});
test("confirm已成功但連線中斷時，以查單恢復，不重複扣款", async () => {
  const f = await fixture();
  await f.approved();
  const p = await f.payment();
  f.setTimeout(true);
  await assert.rejects(f.h.returned(f.returned(p)));
  assert.equal(
    (await db.doc(`payments/${p.paymentId}`).get()).data().status,
    "processing",
  );
  await f.h.refresh(request(f.customer, { paymentId: p.paymentId }));
  assert.equal(
    (await db.doc(`payments/${p.paymentId}`).get()).data().status,
    "paid",
  );
  assert.equal(f.stats().confirms, 1);
});
test("回應金額不一致不可入帳；訂單金額變更後不再送confirm", async () => {
  const f = await fixture();
  await f.approved();
  const p = await f.payment();
  f.setWrongAmount(true);
  await assert.rejects(f.h.returned(f.returned(p)));
  assert.equal(
    (await db.doc(`bookings/${f.bookingId}`).get()).data().paidAmount,
    0,
  );
  const g = await fixture();
  await g.approved();
  const q = await g.payment();
  await db
    .doc(`bookings/${g.bookingId}`)
    .update({ totalPrice: 200, totalPayableAmount: 200 });
  await assert.rejects(g.h.returned(g.returned(q)));
  assert.equal(g.stats().confirms, 0);
});
test("客戶取消後不得confirm；不同客戶不能讀取或取消付款", async () => {
  const f = await fixture();
  await f.approved();
  const p = await f.payment();
  await assert.rejects(
    f.h.resume(request("stranger", { paymentId: p.paymentId })),
    (e) => e.code === "permission-denied",
  );
  await f.h.cancel(request(f.customer, { paymentId: p.paymentId }));
  await assert.rejects(
    f.h.returned(f.returned(p)),
    (e) => e.code === "failed-precondition",
  );
  assert.equal(f.stats().confirms, 0);
});
test("商城LINE Pay付款使用後端金額，付款成功後訂單標成已付款", async () => {
  const f = await fixture({ store: true });
  await f.approved();
  const p = await f.payment();
  await f.h.returned(f.returned(p));
  const o = (
    await db.doc(`shops/${f.shopId}/store_orders/${f.bookingId}`).get()
  ).data();
  assert.equal(o.paymentStatus, "paid");
  assert.equal(o.lastPaymentMethod, "line_pay");
});

test("綠界通知不可讓LINE Pay交易入帳，已失效交易不可發起confirm", async () => {
  const f = await fixture();
  await f.approved();
  const p = await f.payment();
  let response = "";
  const res = {
    status() {
      return this;
    },
    type() {
      return this;
    },
    send(v) {
      response = v;
      return this;
    },
  };
  await require("./payment_callback").ecpayPaymentCallback(
    {
      method: "POST",
      headers: {},
      get() {},
      body: { CustomField1: p.paymentId, MerchantTradeNo: p.merchantTradeNo },
    },
    res,
  );
  assert.equal(response, "0|GatewayMismatch");
  assert.equal(
    (await db.doc(`payments/${p.paymentId}`).get()).data().status,
    "pending",
  );
  await db.doc(`payments/${p.paymentId}`).update({ status: "superseded" });
  await assert.rejects(
    f.h.returned(f.returned(p)),
    (e) => e.code === "failed-precondition",
  );
  assert.equal(f.stats().confirms, 0);
});

test("安親付款沿用共用入帳邏輯，金額與訂金狀態正確", async () => {
  const f = await fixture();
  await db
    .doc(`bookings/${f.bookingId}`)
    .update({ bookingKind: "daycare", serviceType: "daycare" });
  await f.approved();
  const p = await f.payment();
  await f.h.returned(f.returned(p));
  const booking = (await db.doc(`bookings/${f.bookingId}`).get()).data();
  assert.equal(booking.paidAmount, 100);
  assert.equal(booking.paymentStatus, "paid");
  assert.equal(booking.depositPaid, true);
  assert.equal(
    (await db.doc(`line_pay_requests/${p.paymentId}`).get()).data().paymentUrl,
    undefined,
  );
});

test("逾期連結不能confirm，可安全取消後重建；來源路徑不能偽造", async () => {
  const f = await fixture();
  await f.approved();
  const p = await f.payment();
  await db.doc(`line_pay_requests/${p.paymentId}`).update({
    expiresAt: admin.firestore.Timestamp.fromMillis(Date.now() - 1),
  });
  assert.equal(
    (await f.h.resume(request(f.customer, { paymentId: p.paymentId })))
      .paymentUrl,
    "",
  );
  await assert.rejects(
    f.h.returned(f.returned(p)),
    (e) => e.code === "deadline-exceeded",
  );
  assert.equal(f.stats().confirms, 0);
  await f.h.cancel(request(f.customer, { paymentId: p.paymentId }));
  const next = await f.h.create(
    request(f.customer, { ...f.pay, requestId: "after-expired" }),
  );
  assert.notEqual(next.paymentId, p.paymentId);
  await assert.rejects(
    f.h.create(
      request(f.customer, {
        ...f.pay,
        bookingId: "wrong/path/id",
        requestId: "bad-path",
      }),
    ),
    (e) => e.code === "invalid-argument",
  );
});
