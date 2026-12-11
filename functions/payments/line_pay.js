"use strict";
const crypto = require("node:crypto");
const admin = require("firebase-admin");
const { onCall, HttpsError } = require("../platform/inspection_write_guard");
const { onRequest } = require("firebase-functions/v2/https");
const { effectiveMethodIds } = require("./shop_payment_methods");
const { makeClient, paymentUrl, capturedInfo } = require("./line_pay_client");
const {
  verifyBookingForPayment,
  verifyStoreOrderForPayment,
  resolveBookingPaymentIntent,
  resolveRequestedPaymentAmount,
} = require("./payment_verify");
const {
  buildSuccessfulEcpayBookingPaymentUpdates,
} = require("./apply_booking_payment");
const {
  prepareReservationForPayment,
  convertReservationToDeduct,
} = require("../store/store_inventory");
const ROOT = "7FNrECQeqAca9Vu8lBBzTSdcJcg1";
const text = (value) => (typeof value === "string" ? value.trim() : "");
const hash = (value) => crypto.createHash("sha256").update(value).digest("hex");
const now = () => admin.firestore.FieldValue.serverTimestamp();
const fail = (code, message) => {
  throw new HttpsError(code, message);
};
function authenticated(request) {
  if (!request.auth) fail("unauthenticated", "請先登入。");
  return request.auth.uid;
}
function shopIdOf(data) {
  const id = text(data.shopId);
  if (!/^[A-Za-z0-9_-]{1,100}$/.test(id))
    fail("invalid-argument", "店家編號不正確。");
  return id;
}
function publicSetting(data = {}) {
  return {
    reviewStatus: data.reviewStatus || "not_configured",
    environment: data.environment || "sandbox",
    enabled: data.enabled === true,
    platformSuspended: data.platformSuspended === true,
    merchantName: data.merchantName || "",
    rejectionReason: data.rejectionReason || "",
    revision: data.revision || "",
    credentialsConfigured: !!data.revision,
  };
}
function makeHandlers({
  db,
  call = makeClient(),
  projectId = process.env.GCLOUD_PROJECT,
  clock = Date.now,
}) {
  const secret = (shopId) => db.doc(`line_pay_credentials/${shopId}`);
  const version = (shopId, rev) =>
    secret(shopId).collection("versions").doc(rev);
  async function owner(uid, shopId) {
    const s = await db.doc(`shop_members/${shopId}_${uid}`).get();
    const m = s.data() || {};
    if (m.role !== "owner" || m.uid !== uid || m.shopId !== shopId)
      fail("permission-denied", "只有店主可設定 LINE Pay。");
  }
  async function reviewer(uid) {
    if (uid === ROOT) return;
    const s = await db.doc(`platform_users/${uid}`).get();
    const m = s.data() || {};
    if (
      m.enabled !== true ||
      !(
        m.role === "super_admin" ||
        (Array.isArray(m.permissions) &&
          m.permissions.includes("review_payment_applications"))
      )
    ) {
      fail("permission-denied", "你沒有金流審核權限。");
    }
  }
  async function credentials(shopId, rev) {
    if (!/^[a-f0-9-]{36}$/.test(rev || ""))
      fail("failed-precondition", "LINE Pay 憑證版本不正確。");
    const s = await version(shopId, rev).get();
    const c = s.data();
    if (!c || !c.channelId || !c.channelSecret)
      fail("failed-precondition", "LINE Pay 串接資料尚未齊全。");
    return c;
  }
  async function getSetting(request) {
    const uid = authenticated(request);
    const shopId = shopIdOf(request.data || {});
    await owner(uid, shopId);
    return publicSetting((await secret(shopId).get()).data());
  }
  async function submit(request) {
    const uid = authenticated(request),
      data = request.data || {},
      shopId = shopIdOf(data);
    await owner(uid, shopId);
    const channelId = text(data.channelId),
      channelSecret = text(data.channelSecret),
      merchantName = text(data.merchantName),
      environment = text(data.environment);
    if (
      !/^[0-9]{1,30}$/.test(channelId) ||
      !channelSecret ||
      channelSecret.length > 256 ||
      !merchantName ||
      merchantName.length > 100 ||
      !["sandbox", "production"].includes(environment)
    ) {
      fail(
        "invalid-argument",
        "請填寫商店名稱、Channel ID、Channel Secret 與環境。",
      );
    }
    const revision = crypto.randomUUID();
    await db.runTransaction(async (tx) => {
      const current = (await tx.get(secret(shopId))).data() || {};
      const shop = await tx.get(db.doc(`shops/${shopId}`));
      if (!shop.exists) fail("not-found", "找不到店家。");
      if (["pending", "approved"].includes(current.reviewStatus))
        fail("failed-precondition", "待審核或已核准的串接資料不可直接覆寫。");
      const value = {
        reviewStatus: "pending",
        enabled: false,
        merchantName,
        environment,
        revision,
        rejectionReason: "",
        submittedAt: now(),
        submittedBy: uid,
      };
      tx.create(version(shopId, revision), {
        channelId,
        channelSecret,
        environment,
        createdAt: now(),
      });
      tx.set(secret(shopId), value);
      tx.update(db.doc(`shops/${shopId}`), {
        linePaySetting: publicSetting(value),
        updatedAt: now(),
      });
      tx.create(db.collection("line_pay_review_logs").doc(), {
        shopId,
        action: "submitted",
        revision,
        operatedBy: uid,
        createdAt: now(),
      });
    });
    return { success: true, reviewStatus: "pending" };
  }
  async function applications(request) {
    await reviewer(authenticated(request));
    let query = db
      .collection("line_pay_credentials")
      .orderBy(admin.firestore.FieldPath.documentId());
    const cursor = text(request.data?.cursor);
    if (cursor) {
      shopIdOf({ shopId: cursor });
      query = query.startAfter(cursor);
    }
    const rows = await query.limit(51).get(),
      page = rows.docs.slice(0, 50);
    return {
      applications: page.map((s) => ({
        shopId: s.id,
        ...publicSetting(s.data()),
      })),
      nextCursor: rows.docs.length > 50 ? page.at(-1).id : "",
    };
  }
  async function review(request) {
    const uid = authenticated(request),
      data = request.data || {},
      shopId = shopIdOf(data);
    await reviewer(uid);
    if (!["approve", "reject", "suspend", "resume"].includes(data.action))
      fail("invalid-argument", "審核操作不正確。");
    const reason = text(data.reason);
    if (data.action === "reject" && (!reason || reason.length > 500))
      fail("invalid-argument", "請填寫退件原因（500字內）。");
    await db.runTransaction(async (tx) => {
      const value = (await tx.get(secret(shopId))).data();
      if (!value || value.revision !== data.revision)
        fail("failed-precondition", "申請已更新，請重新載入。");
      const c = await tx.get(version(shopId, value.revision));
      if (!c.exists) fail("failed-precondition", "串接資料不存在。");
      const pending = ["approve", "reject"].includes(data.action);
      if (
        pending
          ? value.reviewStatus !== "pending"
          : value.reviewStatus !== "approved"
      )
        fail("failed-precondition", "目前狀態不允許此操作。");
      const next = {
        ...value,
        reviewStatus: pending
          ? data.action === "approve"
            ? "approved"
            : "rejected"
          : "approved",
        enabled: false,
        platformSuspended: data.action === "suspend",
        rejectionReason: data.action === "reject" ? reason : "",
        reviewedBy: uid,
        reviewedAt: now(),
      };
      // Approval alone does not enable collection. Owner must explicitly enable it.
      tx.set(secret(shopId), next);
      tx.update(db.doc(`shops/${shopId}`), {
        linePaySetting: publicSetting(next),
        updatedAt: now(),
      });
      tx.create(db.collection("line_pay_review_logs").doc(), {
        shopId,
        action: data.action,
        revision: value.revision,
        operatedBy: uid,
        createdAt: now(),
      });
    });
    return { success: true };
  }
  async function enable(request) {
    const uid = authenticated(request),
      data = request.data || {},
      shopId = shopIdOf(data);
    await owner(uid, shopId);
    await db.runTransaction(async (tx) => {
      const value = (await tx.get(secret(shopId))).data();
      if (
        !value ||
        value.reviewStatus !== "approved" ||
        value.platformSuspended === true
      )
        fail("failed-precondition", "LINE Pay 尚未核准或已被平台停用。");
      const shop = (await tx.get(db.doc(`shops/${shopId}`))).data() || {};
      if (
        data.enabled !== true &&
        !effectiveMethodIds({
          ...shop,
          linePaySetting: { ...publicSetting(value), enabled: false },
        }).length
      )
        fail("failed-precondition", "請至少保留一種收款方式。");
      value.enabled = data.enabled === true;
      tx.set(secret(shopId), value);
      tx.update(db.doc(`shops/${shopId}`), {
        linePaySetting: publicSetting(value),
        updatedAt: now(),
      });
    });
    return { success: true };
  }
  async function change(request) {
    const uid = authenticated(request),
      shopId = shopIdOf(request.data || {});
    await owner(uid, shopId);
    await db.runTransaction(async (tx) => {
      const value = (await tx.get(secret(shopId))).data();
      if (!value || value.reviewStatus !== "approved")
        fail("failed-precondition", "只有已核准的資料可申請變更。");
      const next = { ...value, reviewStatus: "draft", enabled: false };
      tx.set(secret(shopId), next);
      tx.update(db.doc(`shops/${shopId}`), {
        linePaySetting: publicSetting(next),
        updatedAt: now(),
      });
      tx.create(db.collection("line_pay_review_logs").doc(), {
        shopId,
        action: "change_requested",
        revision: value.revision,
        operatedBy: uid,
        createdAt: now(),
      });
    });
    return { success: true };
  }
  async function verifiedOrder(data, uid) {
    const shopId = shopIdOf(data);
    if (data.sourceType === "store_order") {
      const v = await verifyStoreOrderForPayment({
        shopId,
        orderId: text(data.sourceId),
        userId: uid,
      });
      const held = await db.runTransaction((tx) =>
        prepareReservationForPayment({
          transaction: tx,
          shopId,
          orderId: v.orderId,
          userId: uid,
          expireAt: new Date(clock() + 30 * 60 * 1000),
        }),
      );
      if (!held.held) fail("deadline-exceeded", "庫存保留已過期，請重新下單。");
      return {
        shopId,
        userId: uid,
        sourceType: "store_order",
        sourceId: v.orderId,
        storeOrderId: v.orderId,
        storeOrderCode: v.orderCode,
        bookingId: "",
        amount: v.totalAmount,
        amountType: "full",
        paymentPurpose: "full",
      };
    }
    if (data.sourceType && data.sourceType !== "booking")
      fail("invalid-argument", "付款來源不正確。");
    const v = await verifyBookingForPayment({
      bookingId: text(data.bookingId),
      userId: uid,
      expectedShopId: shopId,
    });
    const intent = resolveBookingPaymentIntent({
      booking: v.booking,
      amountType: text(data.amountType),
      paymentPurpose: text(data.paymentPurpose),
    });
    return {
      shopId,
      userId: uid,
      sourceType: "booking",
      sourceId: v.bookingId,
      bookingId: v.bookingId,
      bookingCode: text(v.booking.bookingCode),
      amount: resolveRequestedPaymentAmount({
        booking: v.booking,
        amountType: intent.chargeType,
      }),
      amountType: intent.amountType,
      paymentPurpose: intent.paymentPurpose,
    };
  }
  async function create(request) {
    const uid = authenticated(request),
      data = request.data || {},
      requestId = text(data.requestId),
      shopId = shopIdOf(data);
    if (
      !requestId ||
      requestId.length > 150 ||
      data.paymentMethod !== "line_pay"
    )
      fail("invalid-argument", "付款請求不正確。");
    const sourceType = data.sourceType ?? "booking";
    const sourceId =
      sourceType === "store_order" ? text(data.sourceId) : text(data.bookingId);
    if (
      !["booking", "store_order"].includes(sourceType) ||
      !sourceId ||
      sourceId.includes("/") ||
      sourceId.length > 150 ||
      !["deposit", "full"].includes(data.amountType)
    )
      fail("invalid-argument", "訂單來源或收款類型不正確。");
    const id = "lp_" + hash(uid + ":" + requestId).slice(0, 40),
      ref = db.doc(`payments/${id}`),
      priv = db.doc(`line_pay_requests/${id}`);
    const existing = (await ref.get()).data();
    if (existing) {
      if (
        existing.userId !== uid ||
        existing.shopId !== shopId ||
        existing.sourceType !==
          (data.sourceType === "store_order" ? "store_order" : "booking") ||
        existing.sourceId !==
          (data.sourceType === "store_order"
            ? text(data.sourceId)
            : text(data.bookingId))
      )
        fail("failed-precondition", "付款請求已用於其他訂單。");
      return resume(request, id);
    }
    // Restoring an existing attempt must not extend a stock hold or request a second charge.
    const activeLock = (
      await db
        .doc(
          "line_pay_order_locks/" +
            hash(shopId + ":" + sourceType + ":" + sourceId),
        )
        .get()
    ).data();
    if (activeLock) {
      const active = (
        await db.doc(`payments/${activeLock.paymentId}`).get()
      ).data();
      if (
        active &&
        active.userId === uid &&
        !["paid", "cancelled", "failed", "expired", "superseded"].includes(
          active.status,
        )
      )
        return resume(request, activeLock.paymentId);
    }
    const order = await verifiedOrder(data, uid);
    if (!Number.isSafeInteger(order.amount) || order.amount <= 0)
      fail("failed-precondition", "訂單金額不正確。 ");
    const platform =
      (await db.doc("platform_settings/payment").get()).data() || {};
    if (
      (platform.enabled ?? platform.paymentEnabled) !== true ||
      platform.linePayEnabled === false ||
      platform.maintenanceMode === true
    )
      fail("unavailable", "平台目前暫停 LINE Pay。");
    const setting = (await secret(shopId).get()).data() || {};
    const shop = (await db.doc(`shops/${shopId}`).get()).data() || {};
    if (
      ["suspended", "disabled", "blocked"].includes(shop.accountStatus) ||
      setting.reviewStatus !== "approved" ||
      setting.enabled !== true ||
      setting.platformSuspended === true
    )
      fail("failed-precondition", "店家 LINE Pay 尚未通過審核或尚未啟用。");
    const c = await credentials(shopId, setting.revision);
    const state = crypto.randomBytes(32).toString("hex"),
      orderId = "LP" + hash(id).slice(0, 30),
      lock = db.doc(
        "line_pay_order_locks/" +
          hash(shopId + ":" + order.sourceType + ":" + order.sourceId),
      );
    const reusableId = await db.runTransaction(async (tx) => {
      const sameId = (await tx.get(ref)).data();
      if (sameId) {
        if (
          sameId.userId !== uid ||
          sameId.shopId !== shopId ||
          sameId.sourceType !== order.sourceType ||
          sameId.sourceId !== order.sourceId
        ) {
          fail("failed-precondition", "付款請求已用於其他訂單。");
        }
        return id;
      }
      const settings = (await tx.get(secret(shopId))).data() || {};
      if (
        settings.revision !== setting.revision ||
        settings.reviewStatus !== "approved" ||
        !settings.enabled ||
        settings.platformSuspended
      )
        fail("failed-precondition", "店家設定已更新。");
      const active = (await tx.get(lock)).data();
      if (active) {
        const old = (
          await tx.get(db.doc(`payments/${active.paymentId}`))
        ).data();
        if (
          old &&
          !["paid", "cancelled", "failed", "expired", "superseded"].includes(
            old.status,
          )
        ) {
          if (
            old.userId === uid &&
            old.amount === order.amount &&
            old.paymentPurpose === order.paymentPurpose &&
            old.amountType === order.amountType
          ) {
            return active.paymentId;
          }
          fail(
            "failed-precondition",
            "此訂單尚有 LINE Pay 付款待確認，請先恢復原交易。",
          );
        }
      }
      tx.create(ref, {
        ...order,
        gateway: "line_pay",
        paymentMethod: "line_pay",
        currency: "TWD",
        status: "creating",
        merchantTradeNo: orderId,
        gatewayTradeNo: "",
        environment: c.environment,
        createdAt: now(),
        updatedAt: now(),
      });
      tx.create(priv, {
        shopId,
        userId: uid,
        revision: setting.revision,
        stateHash: hash(state),
        status: "creating",
        expiresAt: new Date(clock() + 30 * 60 * 1000),
      });
      tx.set(lock, { paymentId: id });
      return "";
    });
    if (reusableId) return resume(request, reusableId);
    const callback = `https://asia-east1-${projectId}.cloudfunctions.net/linePayReturn`;
    let response;
    try {
      response = await call(c, "POST", "/v4/payments/request", {
        amount: order.amount,
        currency: "TWD",
        orderId,
        options: { payment: { capture: true } },
        packages: [
          {
            id: order.sourceType,
            amount: order.amount,
            products: [
              {
                id: "petnest-payment",
                name: "PetNest 訂單付款",
                quantity: 1,
                price: order.amount,
              },
            ],
          },
        ],
        redirectUrls: {
          confirmUrl: `${callback}?paymentId=${id}&state=${state}`,
          cancelUrl: `${callback}?paymentId=${id}&state=${state}&cancel=1`,
        },
      });
    } catch (e) {
      await priv.update({ status: "request_unknown" });
      await ref.update({ status: "processing", updatedAt: now() });
      throw e;
    }
    if (response.returnCode !== "0000") {
      await priv.update({ status: "failed" });
      await ref.update({ status: "failed", updatedAt: now() });
      fail(
        "failed-precondition",
        "LINE Pay 無法建立付款，請確認店家串接資料。",
      );
    }
    const tradeNo = String(response.info?.transactionId || "");
    if (!/^[0-9]{10,30}$/.test(tradeNo)) {
      await priv.update({ status: "request_unknown" });
      await ref.update({ status: "processing" });
      fail("unavailable", "LINE Pay 交易資料待確認。");
    }
    let url;
    try {
      url = paymentUrl(response.info?.paymentUrl?.web, c.environment);
    } catch (e) {
      await priv.update({ status: "request_unknown", transactionId: tradeNo });
      await ref.update({
        status: "processing",
        gatewayTradeNo: tradeNo,
        updatedAt: now(),
      });
      throw e;
    }
    await db.runTransaction(async (tx) => {
      tx.update(priv, {
        status: "requested",
        transactionId: tradeNo,
        paymentUrl: url,
      });
      tx.update(ref, {
        status: "pending",
        gatewayTradeNo: tradeNo,
        updatedAt: now(),
      });
    });
    return {
      success: true,
      paymentId: id,
      paymentUrl: url,
      paymentMethod: "line_pay",
      amountType: order.amountType,
      paymentPurpose: order.paymentPurpose,
      status: "pending",
      environment: c.environment,
      amount: order.amount,
    };
  }
  async function resume(request, explicitId) {
    const uid = authenticated(request),
      id = explicitId || text(request.data?.paymentId);
    if (!/^lp_[a-f0-9]{40}$/.test(id))
      fail("invalid-argument", "付款編號不正確。");
    const p = (await db.doc(`payments/${id}`).get()).data(),
      v = (await db.doc(`line_pay_requests/${id}`).get()).data();
    if (!p || !v || p.userId !== uid)
      fail("permission-denied", "無法存取付款。");
    let url = "";
    if (
      p.status === "pending" &&
      v.status === "requested" &&
      v.expiresAt.toMillis() > clock()
    )
      url = paymentUrl(v.paymentUrl, p.environment);
    return {
      success: true,
      paymentId: id,
      paymentMethod: "line_pay",
      amountType: p.amountType,
      paymentPurpose: p.paymentPurpose,
      status: p.status,
      paymentUrl: url,
      environment: p.environment,
      amount: p.amount,
    };
  }
  async function cancel(request) {
    await resume(request);
    const id = text(request.data.paymentId),
      ref = db.doc(`payments/${id}`),
      priv = db.doc(`line_pay_requests/${id}`);
    await db.runTransaction(async (tx) => {
      const p = (await tx.get(ref)).data(),
        v = (await tx.get(priv)).data();
      const safePending = v.status === "requested" && p.status === "pending";
      const unconfirmedRequest =
        v.status === "request_unknown" && p.status === "processing";
      if (!safePending && !unconfirmedRequest)
        fail("failed-precondition", "付款正在確認或已完成，請先查詢結果。");
      tx.update(priv, {
        status: "cancelled",
        paymentUrl: admin.firestore.FieldValue.delete(),
      });
      tx.update(ref, { status: "cancelled", updatedAt: now() });
    });
    return { success: true };
  }
  async function apply(id) {
    const ref = db.doc(`payments/${id}`),
      priv = db.doc(`line_pay_requests/${id}`);
    await db.runTransaction(async (tx) => {
      const p = (await tx.get(ref)).data();
      if (!p || p.status === "paid") return;
      const orderRef =
        p.sourceType === "store_order"
          ? db.doc(`shops/${p.shopId}/store_orders/${p.sourceId}`)
          : db.doc(`bookings/${p.bookingId}`);
      const o = (await tx.get(orderRef)).data();
      if (!o) fail("not-found", "付款訂單不存在，需人工查帳。");
      if (o.status === "cancelled") {
        tx.update(ref, {
          status: "paid",
          gatewayStatus: "payment_success_requires_review",
          paidAt: now(),
          updatedAt: now(),
        });
        tx.update(priv, {
          status: "paid",
          paymentUrl: admin.firestore.FieldValue.delete(),
        });
        return;
      }
      if (p.sourceType === "store_order") {
        const conflict = o.status === "cancelled" || o.paymentStatus === "paid";
        if (!conflict)
          await convertReservationToDeduct({
            transaction: tx,
            shopId: p.shopId,
            orderId: p.sourceId,
            userId: p.userId,
          });
        tx.update(ref, {
          status: "paid",
          paidAt: now(),
          updatedAt: now(),
          ...(conflict
            ? { gatewayStatus: "payment_success_requires_review" }
            : {}),
        });
        if (!conflict)
          tx.update(orderRef, {
            status: "paid",
            paymentStatus: "paid",
            paidAt: now(),
            lastPaymentId: id,
            lastPaymentMethod: "line_pay",
            lastGatewayTradeNo: p.gatewayTradeNo,
            lastPaymentAmount: p.amount,
            updatedAt: now(),
          });
      } else {
        const result = buildSuccessfulEcpayBookingPaymentUpdates({
          payment: p,
          booking: o,
          paymentId: id,
          merchantTradeNo: p.merchantTradeNo,
          gatewayTradeNo: p.gatewayTradeNo,
          callbackAmount: p.amount,
        });
        const updates = { ...result.bookingUpdate };
        for (const [mark, field] of Object.entries({
          markPaidAt: "paidAt",
          markDepositPaidAt: "depositPaidAt",
          markConfirmedAt: "confirmedAt",
          markSettlementLockedAt: "settlementLockedAt",
          markCompletedAt: "completedAt",
        })) {
          if (updates[mark]) updates[field] = now();
          delete updates[mark];
        }
        if (updates.settlementExceptionAt)
          updates.settlementExceptionAt = now();
        if (updates.settlementLockedReason === "ecpay_top_up_cleared")
          updates.settlementLockedReason = "line_pay_top_up_cleared";
        tx.update(ref, {
          ...result.paymentUpdate,
          paidAt: now(),
          updatedAt: now(),
        });
        tx.update(orderRef, { ...updates, updatedAt: now() });
      }
      tx.update(priv, {
        status: "paid",
        paymentUrl: admin.firestore.FieldValue.delete(),
      });
    });
    // Reuse idempotent operational reports/points without retaining provider payloads.
    try {
      const payment = (await ref.get()).data();
      const {
        applyPaymentReport,
        applyBookingReport,
      } = require("../reports/shop_report_summary");
      await applyPaymentReport(db, id, payment);
      if (payment.sourceType !== "store_order") {
        const booking = (
          await db.doc(`bookings/${payment.bookingId}`).get()
        ).data();
        if (booking) {
          await applyBookingReport(db, payment.bookingId, booking);
          await require("../points/sync_booking_points").syncBookingPoints(db, {
            shopId: payment.shopId,
            bookingId: payment.bookingId,
            booking,
            operatorUid: "system",
          });
        }
      }
      await priv.set({ postProcessingPending: false }, { merge: true });
    } catch (_) {
      await priv.set({ postProcessingPending: true }, { merge: true });
    }
  }
  async function refresh(request) {
    const uid = authenticated(request),
      id = text(request.data?.paymentId);
    await resume(request);
    const p = (await db.doc(`payments/${id}`).get()).data(),
      v = (await db.doc(`line_pay_requests/${id}`).get()).data();
    if (p.status !== "paid") {
      const c = await credentials(p.shopId, v.revision);
      const query = v.transactionId
        ? "transactionId=" + encodeURIComponent(v.transactionId)
        : "orderId=" + encodeURIComponent(p.merchantTradeNo);
      const response = await call(c, "GET", "/v4/payments", null, query);
      // For an ambiguous request response, details may recover the transaction ID.
      if (!p.gatewayTradeNo && response.returnCode === "0000") {
        const found = (response.info || []).find(
          (x) =>
            x.orderId === p.merchantTradeNo &&
            x.transactionType === "PAYMENT" &&
            x.currency === "TWD",
        );
        if (found && /^[0-9]{10,30}$/.test(String(found.transactionId))) {
          p.gatewayTradeNo = String(found.transactionId);
          await db
            .doc(`payments/${id}`)
            .update({ gatewayTradeNo: p.gatewayTradeNo });
          await db
            .doc(`line_pay_requests/${id}`)
            .update({ transactionId: p.gatewayTradeNo });
        }
      }
      if (capturedInfo(response, p, true)) await apply(id);
    }
    if (p.status === "paid") await apply(id);
    return resume({ ...request, auth: { uid } });
  }
  async function returned(query) {
    const id = text(query.paymentId),
      state = text(query.state),
      transactionId = text(query.transactionId);
    if (!/^lp_[a-f0-9]{40}$/.test(id) || !/^[a-f0-9]{64}$/.test(state))
      fail("permission-denied", "付款返回資料不正確。");
    const ref = db.doc(`payments/${id}`),
      priv = db.doc(`line_pay_requests/${id}`);
    const p = (await ref.get()).data(),
      v = (await priv.get()).data();
    if (!p || !v || v.stateHash !== hash(state))
      fail("permission-denied", "付款返回驗證失敗。");
    if (p.status === "paid") return { paid: true };
    if (["cancelled", "expired", "failed", "superseded"].includes(p.status))
      fail("failed-precondition", "這筆付款已失效，請返回訂單。");
    if (query.cancel === "1") {
      await db.runTransaction(async (tx) => {
        const current = (await tx.get(priv)).data();
        if (current.status !== "requested") return;
        tx.update(priv, {
          status: "cancelled",
          paymentUrl: admin.firestore.FieldValue.delete(),
        });
        tx.update(ref, { status: "cancelled", updatedAt: now() });
      });
      return { cancelled: true };
    }
    if (
      transactionId !== v.transactionId ||
      query.orderId !== p.merchantTradeNo
    )
      fail("permission-denied", "LINE Pay 交易與訂單不符。");
    if (v.status === "requested" && v.expiresAt.toMillis() <= clock())
      fail("deadline-exceeded", "付款連結已逾期，請取消後重新建立。 ");
    const claim = await db.runTransaction(async (tx) => {
      const current = (await tx.get(priv)).data();
      if (current.status === "paid") return false;
      if (current.status === "confirming" && current.leaseUntil > clock())
        fail("aborted", "付款確認中，請返回訂單重新查詢。");
      if (
        !["requested", "confirm_unknown", "confirming"].includes(current.status)
      )
        fail("failed-precondition", "此交易無法確認付款。");
      tx.update(priv, { status: "confirming", leaseUntil: clock() + 90000 });
      return true;
    });
    if (!claim) return { paid: true };
    const c = await credentials(p.shopId, v.revision);
    try {
      // Reconcile first after a timeout/crash; never trust a redirect to mark paid.
      if (v.status !== "requested") {
        const details = await call(
          c,
          "GET",
          "/v4/payments",
          null,
          "transactionId=" + encodeURIComponent(transactionId),
        );
        if (capturedInfo(details, p, true)) {
          await apply(id);
          return { paid: true };
        }
      }
      const latestOrder = await verifiedOrder(p, p.userId);
      if (latestOrder.amount !== p.amount)
        fail("failed-precondition", "訂單金額已更新，請返回訂單確認。 ");
      const response = await call(
        c,
        "POST",
        `/v4/payments/${transactionId}/confirm`,
        { amount: p.amount, currency: "TWD" },
      );
      if (!capturedInfo(response, p)) {
        const details = await call(
          c,
          "GET",
          "/v4/payments",
          null,
          "transactionId=" + encodeURIComponent(transactionId),
        );
        if (!capturedInfo(details, p, true))
          fail("unavailable", "付款尚未確認，請返回訂單重新查詢。");
      }
      await apply(id);
      return { paid: true };
    } catch (e) {
      await db.runTransaction(async (tx) => {
        const current = (await tx.get(ref)).data();
        if (current?.status === "paid") return;
        tx.set(
          priv,
          { status: "confirm_unknown", leaseUntil: 0 },
          { merge: true },
        );
        tx.set(
          ref,
          { status: "processing", updatedAt: now() },
          { merge: true },
        );
      });
      throw e;
    }
  }
  return {
    getSetting,
    submit,
    applications,
    review,
    enable,
    create,
    resume,
    refresh,
    returned,
    cancel,
    change,
  };
}
let handlers;
function live() {
  return (handlers ||= makeHandlers({
    db: admin.firestore(),
    projectId: process.env.GCLOUD_PROJECT || admin.app().options.projectId,
  }));
}
const opts = { region: "asia-east1", timeoutSeconds: 120 };
for (const [exportName, method] of Object.entries({
  getLinePaySetting: "getSetting",
  submitLinePaySetting: "submit",
  listLinePayApplications: "applications",
  reviewLinePaySetting: "review",
  setLinePayEnabled: "enable",
  createLinePayPayment: "create",
  resumeLinePayPayment: "resume",
  refreshLinePayPayment: "refresh",
  cancelLinePayPayment: "cancel",
  requestLinePaySettingChange: "change",
}))
  exports[exportName] = onCall(opts, (request) => live()[method](request));
exports.linePayReturn = onRequest(
  { ...opts, invoker: "public" },
  async (req, res) => {
    res.set("Cache-Control", "no-store");
    res.set(
      "Content-Security-Policy",
      "default-src 'none'; style-src 'unsafe-inline'",
    );
    res.set("Referrer-Policy", "no-referrer");
    res.set("X-Content-Type-Options", "nosniff");
    if (req.method !== "GET") {
      res.status(405).send("Method Not Allowed");
      return;
    }
    let message = "付款尚待確認，請返回 PetNest 訂單重新查詢。";
    try {
      const result = await live().returned(req.query);
      message = result.paid
        ? "LINE Pay 付款已確認。請返回 PetNest 查看訂單。"
        : "已取消付款。請返回 PetNest 查看訂單。";
    } catch (_) {
      /* No credential/URL/query logging. */
    }
    res
      .status(200)
      .type("html")
      .send(
        `<!doctype html><html lang="zh-Hant"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>LINE Pay 付款結果</title><body><main style="max-width:36rem;margin:4rem auto;padding:1rem;font-family:sans-serif"><h1>LINE Pay 付款結果</h1><p>${message}</p><p>若訂單尚未更新，請使用「重新查詢付款」。</p></main></body></html>`,
      );
  },
);
exports.makeHandlers = makeHandlers;
