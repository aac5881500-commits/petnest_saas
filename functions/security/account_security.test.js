"use strict";
const {test} = require("node:test");
const assert = require("node:assert/strict");
const {createAccountSecurity, activeSession, requireAccountAccess} = require("./account_security");

class HttpsError extends Error {
  constructor(code, message) { super(message); this.code = code; }
}

function fixture() {
  let time = 1807000000000;
  const rows = new Map();
  const tokens = new Map();
  const messages = [];
  const updates = [];
  let queue = Promise.resolve();
  const failures = {};
  const clone = (v) => v === undefined ? undefined : structuredClone(v);
  const ref = (path) => ({path, get: async () => snap(path),
    update: async (v) => rows.set(path, {...rows.get(path), ...clone(v)})});
  const snap = (path) => ({data: () => clone(rows.get(path))});
  const db = {doc: ref, runTransaction: (f) => {
    const next = queue.then(async () => {
      const writes = [];
      const tx = {get: async (r) => snap(r.path),
        set: (r, v) => writes.push(() => rows.set(r.path, clone(v))),
        update: (r, v) => writes.push(() => {
          assert(rows.has(r.path), `Missing update target: ${r.path}`);
          rows.set(r.path, {...rows.get(r.path), ...clone(v)});
        })};
      const result = await f(tx);
      writes.forEach((write) => write());
      return result;
    });
    queue = next.catch(() => {});
    return next;
  }};
  const account = {email: "owner@example.com", emailVerified: true,
    disabled: false, tokensValidAfterTime: "1970-01-01"};
  const auth = {getUser: async () => ({...account}),
    createCustomToken: async (uid, claims) => {
      if (failures.sign) throw new Error("sign failed");
      const token = `token-${tokens.size}`;
      tokens.set(token, {...claims, auth_time: Math.floor(time / 1000)});
      return token;
    },
    revokeRefreshTokens: async () => {
      if (failures.revoke) throw new Error("revoke failed");
    },
    updateUser: async (uid, patch) => {
      if (failures.update) throw new Error("update failed");
      updates.push({uid, ...patch}); Object.assign(account, patch);
    }};
  const api = createAccountSecurity({admin: {firestore: () => db, auth: () => auth},
    HttpsError, now: () => time, send: async (m) => {
      if (failures.mail) throw new Error("mail failed"); messages.push(m);
    }});
  const request = (data = {}, claims = {}) => ({data, auth: {uid: "u1", token: {
    auth_time: Math.floor(time / 1000), firebase: {sign_in_provider: "password"}, ...claims}}});
  const enroll = async (device = "phone", replace = false) => api.session(request({device, replace}));
  const state = () => rows.get("account_security/u1");
  const recovery = (data) => api.recover({data: {email: account.email, ...data}});
  const code = () => messages.at(-1).text.match(/：([0-9]{6})/)[1];
  return {api, db, rows, tokens, messages, updates, failures, account, request,
    enroll, state, recovery, code, advance: (ms) => { time += ms; }};
}

test("phone and computer can remain signed in together", async () => {
  const f = fixture();
  const p = await f.enroll(); const c = await f.enroll("computer");
  assert(activeSession(f.state(), f.tokens.get(p.customToken)));
  assert(activeSession(f.state(), f.tokens.get(c.customToken)));
});
test("same-device conflict requires explicit replacement and preserves old session", async () => {
  const f = fixture(); const old = await f.enroll();
  assert.deepEqual(await f.enroll(), {status: "conflict"});
  assert(activeSession(f.state(), f.tokens.get(old.customToken)));
});
test("replacement invalidates only its own device group", async () => {
  const f = fixture(); const p = await f.enroll(); const c = await f.enroll("computer");
  const next = await f.enroll("phone", true);
  assert(!activeSession(f.state(), f.tokens.get(p.customToken)));
  assert(activeSession(f.state(), f.tokens.get(next.customToken)));
  assert(activeSession(f.state(), f.tokens.get(c.customToken)));
  await assert.rejects(requireAccountAccess(f.request({}, f.tokens.get(p.customToken)),
    f.db, HttpsError), {code: "permission-denied"});
});
test("displaced device can lock all devices using its short-lived receipt", async () => {
  const f = fixture(); const p = await f.enroll(); const c = await f.enroll("computer");
  const next = await f.enroll("phone", true);
  await f.api.lock({data: {lockTicket: p.lockTicket}});
  for (const t of [p, c, next]) assert(!activeSession(f.state(), f.tokens.get(t.customToken)));
  assert.deepEqual(await f.enroll(), {status: "locked"});
});
test("knowing an email or authenticated UID cannot lock another account", async () => {
  const f = fixture(); await f.enroll();
  await assert.rejects(f.api.lock(f.request({lockTicket: "a".repeat(64)})),
    {code: "permission-denied"});
  assert.equal(f.state().locked, false);
});
test("displaced receipt expires after 15 minutes", async () => {
  const f = fixture(); const p = await f.enroll(); await f.enroll("phone", true);
  f.advance(900001);
  await assert.rejects(f.api.lock({data: {lockTicket: p.lockTicket}}),
    {code: "permission-denied"});
});
test("active long-running session can still emergency lock", async () => {
  const f = fixture(); const p = await f.enroll(); f.advance(32 * 86400000);
  await f.api.lock({data: {lockTicket: p.lockTicket}});
  assert(f.state().locked);
});
test("unverified mailbox cannot establish an unrecoverable lock", async () => {
  const f = fixture(); f.account.emailVerified = false;
  await assert.rejects(f.enroll(), {code: "failed-precondition"});
  assert.equal(f.state(), undefined);
});
test("custom stale token cannot silently reclaim its displaced session", async () => {
  const f = fixture(); const old = await f.enroll(); await f.enroll("phone", true);
  assert.deepEqual(await f.api.session(f.request({device: "phone", replace: true},
    {...f.tokens.get(old.customToken), firebase: {sign_in_provider: "custom"}})),
  {status: "displaced"});
});
test("IAM signing failure never displaces current device", async () => {
  const f = fixture(); const old = await f.enroll(); f.failures.sign = true;
  await assert.rejects(f.enroll("phone", true));
  assert(activeSession(f.state(), f.tokens.get(old.customToken)));
});
test("Auth revocation failure still leaves Rules and callables locked", async () => {
  const f = fixture(); const p = await f.enroll(); f.failures.revoke = true;
  const result = await f.api.lock({data: {lockTicket: p.lockTicket}});
  assert(result.revocationPending); assert(f.state().locked);
  await assert.rejects(requireAccountAccess(f.request({}, f.tokens.get(p.customToken)),
    f.db, HttpsError), {code: "permission-denied"});
});
test("mail failure never reports a delivered code or unlocks", async () => {
  const f = fixture(); const p = await f.enroll();
  await f.api.lock({data: {lockTicket: p.lockTicket}}); f.failures.mail = true;
  await assert.rejects(f.recovery({action: "send"}), {code: "unavailable"});
  assert(f.state().locked);
  assert.equal(f.rows.get("account_security_challenges/u1").delivered, false);
});
test("wrong codes commit attempt counts and stop at five", async () => {
  const f = fixture(); const p = await f.enroll();
  await f.api.lock({data: {lockTicket: p.lockTicket}});
  const {challengeId} = await f.recovery({action: "send"});
  const wrong = f.code() === "000000" ? "111111" : "000000";
  for (let i = 0; i < 5; i++) await assert.rejects(f.recovery({action: "verify",
    challengeId, code: wrong, newPassword: "a-safe-password-123"}), {code: "permission-denied"});
  assert.equal(f.rows.get("account_security_challenges/u1").attempts, 5);
  await assert.rejects(f.recovery({action: "verify", challengeId,
    code: f.code(), newPassword: "a-safe-password-123"}), {code: "permission-denied"});
  assert(f.state().locked);
});
test("expired code cannot recover account", async () => {
  const f = fixture(); const p = await f.enroll();
  await f.api.lock({data: {lockTicket: p.lockTicket}});
  const {challengeId} = await f.recovery({action: "send"}); f.advance(300001);
  await assert.rejects(f.recovery({action: "verify", challengeId,
    code: f.code(), newPassword: "a-safe-password-123"}), {code: "permission-denied"});
});
test("successful recovery resets password, clears sessions, rejects replay and old receipts", async () => {
  const f = fixture(); const old = await f.enroll(); const p = await f.enroll("phone", true);
  await f.api.lock({data: {lockTicket: p.lockTicket}}); f.advance(1000);
  const {challengeId} = await f.recovery({action: "send"});
  const attempt = {action: "verify", challengeId, code: f.code(), newPassword: "a-safe-password-123"};
  assert.deepEqual(await f.recovery(attempt), {status: "recovered"});
  assert.deepEqual(f.state().sessions, {}); assert.equal(f.state().locked, false);
  assert.equal(f.updates[0].password, attempt.newPassword);
  await assert.rejects(f.recovery(attempt));
  await assert.rejects(f.api.lock({data: {lockTicket: old.lockTicket}}), {code: "permission-denied"});
  await assert.rejects(f.enroll(), {code: "unauthenticated"});
  f.advance(2000); assert.equal((await f.enroll()).status, "enrolled");
});
test("partial Auth recovery failure keeps account locked and permits retry", async () => {
  const f = fixture(); const p = await f.enroll();
  await f.api.lock({data: {lockTicket: p.lockTicket}});
  const {challengeId} = await f.recovery({action: "send"}); f.failures.revoke = true;
  await assert.rejects(f.recovery({action: "verify", challengeId,
    code: f.code(), newPassword: "a-safe-password-123"}), {code: "unavailable"});
  assert(f.state().locked); assert.equal(f.state().recovering, false);
  f.advance(61000); f.failures.revoke = false;
  assert((await f.recovery({action: "send"})).challengeId);
});
test("resend cooldown is enforced and recovery email cannot be chosen by caller", async () => {
  const f = fixture(); const p = await f.enroll();
  await f.api.lock({data: {lockTicket: p.lockTicket}});
  await f.recovery({action: "send"});
  await assert.rejects(f.recovery({action: "send"}), {code: "resource-exhausted"});
  await f.recovery({action: "send", email: "attacker@example.com"});
  assert.equal(f.messages.length, 1);
  assert.equal(f.messages[0].to, "owner@example.com");
});
test("concurrent replacements leave exactly one active phone and preserve computer", async () => {
  const f = fixture(); await f.enroll(); const c = await f.enroll("computer");
  const phones = await Promise.all([f.enroll("phone", true), f.enroll("phone", true)]);
  assert.equal(phones.filter((p) => activeSession(f.state(), f.tokens.get(p.customToken))).length, 1);
  assert(activeSession(f.state(), f.tokens.get(c.customToken)));
});
test("normal logout invalidates that session and its lock receipt, preserving computer", async () => {
  const f = fixture(); const p = await f.enroll(); const c = await f.enroll('computer');
  await f.api.end(f.request({}, f.tokens.get(p.customToken)));
  assert(!activeSession(f.state(), f.tokens.get(p.customToken)));
  assert(activeSession(f.state(), f.tokens.get(c.customToken)));
  await assert.rejects(f.api.lock({data: {lockTicket: p.lockTicket}}), {code: 'permission-denied'});
  assert.equal((await f.enroll()).status, 'enrolled');
});
test("signed current session can renew a missing receipt without replacing another device", async () => {
  const f = fixture(); const p = await f.enroll(); const c = await f.enroll('computer');
  const result = await f.api.session(f.request({device: 'phone', renewTicket: true},
    f.tokens.get(p.customToken)));
  assert.equal(result.status, 'active'); assert(result.lockTicket);
  assert(activeSession(f.state(), f.tokens.get(p.customToken)));
  assert(activeSession(f.state(), f.tokens.get(c.customToken)));
  await assert.rejects(f.api.lock({data: {lockTicket: p.lockTicket}}), {code: 'permission-denied'});
  await f.api.lock({data: {lockTicket: result.lockTicket}}); assert(f.state().locked);
});
test("root inspection access is also blocked when root account is emergency locked", async () => {
  const f = fixture();
  f.rows.set('account_security/7FNrECQeqAca9Vu8lBBzTSdcJcg1', {locked: true});
  await assert.rejects(requireAccountAccess(f.request({}, {petnestInspection: true}),
    f.db, HttpsError), {code: 'permission-denied'});
});
