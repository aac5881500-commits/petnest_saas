"use strict";
const crypto = require("node:crypto");
const { HttpsError } = require("firebase-functions/v2/https");

function parseResponse(text) {
  // LINE Pay IDs exceed Number.MAX_SAFE_INTEGER. Preserve digits BEFORE parsing.
  return JSON.parse(
    text.replace(
      /("(?:transactionId|refundTransactionId)"\s*:\s*)([0-9]+)(?=\s*[,}])/g,
      '$1"$2"',
    ),
  );
}
function paymentUrl(value, environment) {
  if (!["sandbox", "production"].includes(environment))
    throw new HttpsError("failed-precondition", "LINE Pay 環境不正確。");
  const url = new URL(value);
  const host =
    environment === "sandbox" ? "sandbox-web-pay.line.me" : "web-pay.line.me";
  if (
    url.protocol !== "https:" ||
    url.hostname !== host ||
    url.username ||
    url.password ||
    url.port
  ) {
    throw new HttpsError("unavailable", "LINE Pay 回傳的付款網址不正確。");
  }
  return url.href;
}
function makeClient(fetchImpl = fetch) {
  return async function call(
    credentials,
    method,
    path,
    data = null,
    query = "",
  ) {
    if (!["sandbox", "production"].includes(credentials.environment)) {
      throw new HttpsError("failed-precondition", "LINE Pay 環境尚未設定。");
    }
    const host =
      credentials.environment === "sandbox"
        ? "sandbox-api-pay.line.me"
        : "api-pay.line.me";
    const nonce = crypto.randomUUID();
    const body = data ? JSON.stringify(data) : "";
    const message =
      credentials.channelSecret +
      path +
      (method === "GET" ? query : body) +
      nonce;
    const signature = crypto
      .createHmac("sha256", credentials.channelSecret)
      .update(message)
      .digest("base64");
    try {
      const res = await fetchImpl(
        `https://${host}${path}${query ? "?" + query : ""}`,
        {
          method,
          headers: {
            "Content-Type": "application/json",
            "X-LINE-ChannelId": credentials.channelId,
            "X-LINE-Authorization-Nonce": nonce,
            "X-LINE-Authorization": signature,
          },
          ...(method === "POST" ? { body } : {}),
          signal: AbortSignal.timeout(45000),
        },
      );
      if (!res.ok) throw new Error("upstream transport failure");
      return parseResponse(await res.text());
    } catch (_) {
      // Never include headers, credentials, raw responses or fetch errors in logs/errors.
      throw new HttpsError(
        "unavailable",
        "LINE Pay 暫時無法確認結果，請重新查詢付款狀態，勿重複付款。",
      );
    }
  };
}
function capturedInfo(response, payment, requireCurrency = false) {
  if (response.returnCode !== "0000") return null;
  const list = Array.isArray(response.info) ? response.info : [response.info];
  return (
    list.find(
      (info) =>
        info &&
        String(info.transactionId) === payment.gatewayTradeNo &&
        info.orderId === payment.merchantTradeNo &&
        (!requireCurrency || info.currency === "TWD") &&
        (requireCurrency
          ? info.transactionType === "PAYMENT"
          : !info.transactionType || info.transactionType === "PAYMENT") &&
        Array.isArray(info.payInfo) &&
        info.payInfo.reduce((s, p) => s + Number(p.amount || 0), 0) ===
          payment.amount,
    ) || null
  );
}
module.exports = { makeClient, parseResponse, paymentUrl, capturedInfo };
