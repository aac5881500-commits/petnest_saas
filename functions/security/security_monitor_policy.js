"use strict";
const crypto = require("node:crypto");
const {isIP} = require("node:net");
const {isDeepStrictEqual} = require("node:util");
const ROOT = "7FNrECQeqAca9Vu8lBBzTSdcJcg1";
const KINDS = new Set(["sign_in_success", "sign_in_failure", "sign_in_unknown",
  "session_established", "session_replaced", "session_conflict", "session_denied",
  "account_locked", "account_recovered", "bank_settings_changed", "shop_permissions_changed",
  "platform_permissions_changed", "payment_changed", "points_changed"]);
const text = (s, max = 160) => typeof s === "string" ? s.replace(/[\x00-\x1f\x7f]/g, "").slice(0, max) : "";
const hash = (s) => crypto.createHash("sha256").update(s).digest("hex");
function canReadSecurity(uid, user) {
  return uid === ROOT || user?.enabled === true &&
    (user.role === "super_admin" || Array.isArray(user.permissions) && user.permissions.includes("view_platform_logs"));
}
function sourceOf(request) {
  const verifiedId = text(request.app?.appId);
  const known = {"1:38879325834:web:ae2e59521bfcb9cbd40773": "web",
    "1:38879325834:android:72bf7d2447f14b7bd40773": "android",
    "1:38879325834:ios:b6bfb27139fb4d08d40773": "ios"};
  const reported = request.data?.clientPlatform;
  const ip = text(request.rawRequest?.ip || "");
  return {
    ip: isIP(ip) ? ip : "",
    platform: known[verifiedId] || (["web", "android", "ios", "windows", "macos", "linux"].includes(reported) ? reported : "unknown"),
    sourceVerified: !!known[verifiedId],
    userAgent: text(request.rawRequest?.headers?.["user-agent"] || ""),
  };
}
function safeEvent(input) {
  if (!KINDS.has(input.kind) || !Number.isFinite(input.at)) return null;
  return {id: text(input.id, 200), kind: input.kind, at: input.at,
    uid: text(input.uid, 128), accountLabel: text(input.accountLabel, 100),
    accountKey: text(input.accountKey, 128), actor: text(input.actor, 160),
    actorType: text(input.actorType, 30), target: text(input.target, 200),
    shopId: text(input.shopId, 100), ip: isIP(input.ip || "") ? input.ip : "",
    platform: ["web", "android", "ios", "windows", "macos", "linux"].includes(input.platform) ? input.platform : "unknown",
    sourceVerified: input.sourceVerified === true, reasonCode: text(input.reasonCode, 50),
    userAgent: text(input.userAgent, 160),
    changes: Array.isArray(input.changes) ? input.changes.slice(0, 20).map(c => ({
      field: text(c.field, 60), before: text(String(c.before ?? "—"), 120), after: text(String(c.after ?? "—"), 120),
    })) : [],
  };
}
function identityEvent(entry) {
  const p = entry.jsonPayload || entry.protoPayload || {};
  const method = p.methodName || p.method || "";
  if (!/SignInWith(?:Password|Idp|EmailLink|PhoneNumber|CustomToken)$/.test(method)) return null;
  const response = p.response || {};
  const defaultRpcSuccess = p["@type"] === "type.googleapis.com/google.cloud.identitytoolkit.logging.RequestLog" &&
    p.status && typeof p.status === "object" && Object.keys(p.status).length === 0;
  const rawCode = p.status?.code ?? (defaultRpcSuccess ? 0 : undefined) ?? p.error?.code ?? response.error?.code;
  const httpCode = entry.httpRequest?.status;
  const hasError = rawCode != null && String(rawCode) !== "0" || Number(httpCode) >= 400;
  const success = rawCode != null && String(rawCode) === "0" || Number(httpCode) >= 200 && Number(httpCode) < 300 || !!response.localId;
  const uid = text(response.localId || p.request?.localId || p.metadata?.userId || "", 128);
  const account = text(p.request?.email || response.email || p.metadata?.email || uid, 200).toLowerCase();
  const emailParts = account.split("@");
  const label = emailParts.length === 2 ? emailParts[0].slice(0, 1) + "***@" + emailParts[1] : "";
  const at = Date.parse(entry.timestamp || "");
  if (!Number.isFinite(at)) return null;
  return safeEvent({id: text(entry.insertId || hash(JSON.stringify([method, at, uid, account, rawCode]))),
    kind: hasError ? "sign_in_failure" : success ? "sign_in_success" : "sign_in_unknown",
    at, uid, accountLabel: label, accountKey: account ? hash(account) : "",
    ip: p.requestMetadata?.callerIp || entry.httpRequest?.remoteIp || "",
    platform: "unknown", sourceVerified: false, userAgent: p.requestMetadata?.callerSuppliedUserAgent || "",
    reasonCode: hasError ? "authentication_rejected" : "", changes: []});
}
function changeValue(field, value) {
  if (value == null) return "—";
  if (["bankName", "accountName", "accountNumber"].includes(field)) {
    const s = String(value); return s ? "****" + s.slice(-4) : "空白";
  }
  if (Array.isArray(value)) return value.map(v => text(String(v), 30)).join(", ").slice(0, 120);
  if (value && typeof value === "object") return Object.keys(value).filter(k => value[k] === true).sort().join(", ").slice(0, 120);
  return text(String(value), 120);
}
function auditEvent(event, kind, fields) {
  const before = event.data?.before?.exists ? event.data.before.data() : {};
  const after = event.data?.after?.exists ? event.data.after.data() : {};
  const changes = fields.filter(k => !isDeepStrictEqual(before[k], after[k])).map(field => ({
    field, before: changeValue(field, before[field]), after: changeValue(field, after[field]),
  }));
  if (!changes.length) return null;
  const at = Date.parse(event.time || "");
  return safeEvent({id: event.id, kind, at, uid: event.params?.uid || after.userId || before.userId || "",
    actor: event.authId || "", actorType: event.authType || "unknown",
    shopId: event.params?.shopId || after.shopId || before.shopId || "",
    target: event.document || event.data?.after?.ref?.path || event.data?.before?.ref?.path || "", changes});
}
function summarize(events) {
  const unique = [...new Map(events.filter(Boolean).map(e => [e.kind + ":" + e.id, e])).values()].sort((a,b) => a.at-b.at);
  const alerts = []; const ips = new Map(); const accounts = new Map(); const alertedIps = new Set();
  for (const e of unique) {
    if (e.kind === "sign_in_failure") {
      if (e.ip) {
        const times = (ips.get(e.ip) || []).filter(t => e.at-t <= 300000); times.push(e.at); ips.set(e.ip,times);
        if (times.length >= 10 && !alertedIps.has(e.ip)) {
          alertedIps.add(e.ip); alerts.push({kind:"repeated_failures",at:e.at,ip:e.ip,uid:e.uid,accountLabel:e.accountLabel});
        }
      }
      if (e.accountKey) {
        const times=(accounts.get(e.accountKey)||[]).filter(t=>e.at-t<=600000);times.push(e.at);accounts.set(e.accountKey,times);
      }
    } else if (e.kind === "sign_in_success" && e.accountKey &&
        (accounts.get(e.accountKey)||[]).filter(t=>e.at-t<=600000).length >= 5) {
      alerts.push({kind:"success_after_failures",at:e.at,ip:e.ip,uid:e.uid,accountLabel:e.accountLabel});accounts.delete(e.accountKey);
    } else if (["session_replaced","bank_settings_changed","shop_permissions_changed","platform_permissions_changed"].includes(e.kind)) {
      alerts.push({kind:e.kind,at:e.at,ip:e.ip,uid:e.uid,accountLabel:e.accountLabel});
    }
  }
  const count=k=>unique.filter(e=>e.kind===k).length;
  return {counts:{signInFailures:count("sign_in_failure"),signInSuccesses:count("sign_in_success"),
    sessions:count("session_established")+count("session_replaced"),
    sensitiveChanges:unique.filter(e=>e.kind.endsWith("_changed")).length,alerts:alerts.length},
    alerts:alerts.sort((a,b)=>b.at-a.at).slice(0,50),events:unique.reverse()};
}
module.exports={ROOT,canReadSecurity,sourceOf,safeEvent,identityEvent,auditEvent,summarize,hash};
