"use strict";
const crypto = require("node:crypto");
const email = require("../platform/shop_deletion_email");
const hash = (s) => crypto.createHash("sha256").update(s).digest("hex");
const random = () => crypto.randomBytes(32).toString("hex");
const GRACE = 15 * 60 * 1000;
const TICKET_LIFE = 30 * 24 * 60 * 60 * 1000;

function activeSession(state, claims) {
  if (!state) return true; // Existing accounts migrate on their next login.
  if (state.locked || state.recovering) return false;
  const slot = claims.petnestDevice;
  return ["phone", "computer"].includes(slot) &&
    !!claims.petnestSession &&
    state.sessions?.[slot]?.id === claims.petnestSession;
}

async function requireAccountAccess(request, db, HttpsError) {
  if (!request.auth) return;
  const claims = request.auth.token || {};
  // Read-only inspection identities also lose access when their root is locked.
  const uid = claims.petnestInspection === true ?
    "7FNrECQeqAca9Vu8lBBzTSdcJcg1" : request.auth.uid;
  const state = (await db.doc(`account_security/${uid}`).get()).data();
  if (claims.petnestInspection === true ? state && (state.locked ||
      state.recovering || Number(claims.auth_time) * 1000 <= (state.recoveredAt || 0)) :
    !activeSession(state, claims)) {
    throw new HttpsError("permission-denied", "登入已失效或帳號已鎖定，請開啟帳號安全頁面。",
      {accountSecurity: true});
  }
}

// Dependencies are injectable so concurrency, mail failure and recovery can be
// tested without touching a real user or sending real mail.
function createAccountSecurity({admin, HttpsError, send, now = Date.now}) {
  const db = admin.firestore();
  const auth = admin.auth();
  const fail = (code, message) => { throw new HttpsError(code, message); };
  const stateRef = (uid) => db.doc(`account_security/${uid}`);

  async function identity(request) {
    const a = request.auth;
    if (!a || a.token?.petnestInspection ||
        a.token?.firebase?.sign_in_provider === "anonymous") {
      fail("unauthenticated", "請先登入帳號。");
    }
    return a;
  }

  async function session(request) {
    const a = await identity(request);
    const data = request.data || {};
    const slot = data.device;
    if (!["phone", "computer"].includes(slot)) {
      fail("invalid-argument", "裝置類型無效。");
    }
    const ref = stateRef(a.uid);
    const existing = (await ref.get()).data();
    if (existing?.locked) return {status: "locked"};
    if (a.token.petnestSession) {
      if (!activeSession(existing, a.token)) return {status: "displaced"};
      if (data.renewTicket !== true) return {status: "active"};
      const ticket = random();
      const ticketHash = hash(ticket);
      return db.runTransaction(async (tx) => {
        const s = (await tx.get(ref)).data();
        if (!activeSession(s, a.token)) return {status: s?.locked ? "locked" : "displaced"};
        const device = a.token.petnestDevice;
        tx.set(db.doc(`account_security_tickets/${ticketHash}`), {
          uid: a.uid, session: a.token.petnestSession, device,
          createdAt: now(), expiresAt: now() + TICKET_LIFE,
        });
        tx.update(ref, {sessions: {...s.sessions,
          [device]: {...s.sessions[device], ticketHash}}});
        return {status: "active", lockTicket: ticket};
      });
    }
    const account = await auth.getUser(a.uid);
    const authTime = Number(a.token.auth_time) * 1000;
    if (account.disabled || !Number.isFinite(authTime) ||
        authTime <= (existing?.minAuthTime || 0) ||
        authTime < Date.parse(account.tokensValidAfterTime || "1970-01-01") ||
        now() - authTime > 5 * 60 * 1000 ||
        a.token.firebase?.sign_in_provider === "custom") {
      fail("unauthenticated", "請重新登入後再繼續。");
    }
    if (!account.emailVerified || !account.email) {
      fail("failed-precondition", "請先完成註冊信箱驗證，才能啟用登入保護。");
    }
    const id = random();
    const ticket = random();
    // Signing happens before the transaction, so IAM/signing failure never
    // displaces the currently active device.
    const customToken = await auth.createCustomToken(a.uid,
      {petnestSession: id, petnestDevice: slot});
    const result = await db.runTransaction(async (tx) => {
      const s = (await tx.get(ref)).data();
      if (s?.locked) return {status: "locked"};
      if (authTime <= (s?.minAuthTime || 0)) {
        fail("unauthenticated", "請重新登入。");
      }
      const old = s?.sessions?.[slot];
      if (old && data.replace !== true) return {status: "conflict"};
      const mailbox = s?.recoveryEmail || account.email.trim().toLowerCase();
      const mailboxRef = db.doc(`account_security_mailboxes/${hash(mailbox)}`);
      const mapping = (await tx.get(mailboxRef)).data();
      if (mapping && mapping.uid !== a.uid) {
        fail("failed-precondition", "復原信箱已被其他帳號使用，請聯絡客服。");
      }
      if (old?.ticketHash) {
        tx.update(db.doc(`account_security_tickets/${old.ticketHash}`),
          {displacedAt: now()});
      }
      const ticketHash = hash(ticket);
      tx.set(db.doc(`account_security_tickets/${ticketHash}`), {
        uid: a.uid, session: id, device: slot, createdAt: now(),
        expiresAt: now() + TICKET_LIFE,
      });
      tx.set(mailboxRef, {uid: a.uid});
      tx.set(ref, {...s, locked: false, recoveryEmail: mailbox,
        sessions: {...s?.sessions, [slot]: {id, ticketHash, since: now()}},
        updatedAt: now()});
      return {status: "enrolled", customToken, lockTicket: ticket};
    });
    return result;
  }

  async function lock(request) {
    const ticket = String(request.data?.lockTicket || "");
    if (!/^[a-f0-9]{64}$/.test(ticket)) {
      fail("permission-denied", "請從已登入或剛被登出的裝置操作緊急鎖定。");
    }
    const ticketRef = db.doc(`account_security_tickets/${hash(ticket)}`);
    const receipt = (await ticketRef.get()).data();
    if (!receipt) fail("permission-denied", "鎖定授權已失效。");
    const shouldRevoke = await db.runTransaction(async (tx) => {
      const t = (await tx.get(ticketRef)).data();
      const ref = stateRef(receipt.uid);
      const s = (await tx.get(ref)).data();
      if (!t || t.revoked || t.uid !== receipt.uid ||
          !s || !s.recoveryEmail) fail("permission-denied", "鎖定授權已失效。");
      if (s.locked) return false;
      const current = s.sessions?.[t.device]?.id === t.session &&
        s.sessions?.[t.device]?.ticketHash === hash(ticket);
      if (s.recovering || (s.recoveredAt && t.createdAt <= s.recoveredAt)) {
        fail("permission-denied", "鎖定授權已失效。");
      }
      if (!current && (!t.displacedAt || now() - t.displacedAt > GRACE)) {
        fail("permission-denied", "緊急鎖定授權已過期，請使用信箱復原或聯絡客服。");
      }
      // State is committed first: Rules and callables block even if Auth's
      // revocation service is temporarily unavailable.
      tx.update(ref, {locked: true, lockedAt: now(), updatedAt: now()});
      return true;
    });
    if (!shouldRevoke) return {status: "locked"};
    try { await auth.revokeRefreshTokens(receipt.uid); } catch (_) {
      // No credentials are logged. State remains locked; retry is safe.
      return {status: "locked", revocationPending: true};
    }
    return {status: "locked"};
  }

  async function recover(request) {
    const data = request.data || {};
    const mailbox = String(data.email || "").trim().toLowerCase();
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(mailbox) || mailbox.length > 254) {
      fail("invalid-argument", "請輸入有效的註冊信箱。");
    }
    const mapping = (await db.doc(`account_security_mailboxes/${hash(mailbox)}`)
      .get()).data();
    const uid = mapping?.uid;
    const s = uid ? (await stateRef(uid).get()).data() : null;
    const eligible = s?.locked && s.recoveryEmail === mailbox;
    if (data.action === "send") {
      const id = random();
      // Identical response for unknown, unlocked and locked email addresses.
      if (!eligible) return {challengeId: id, retryAfterSeconds: 60};
      const code = email.generateCode();
      const salt = email.generateSalt();
      const codeHash = await email.hashCode(code, salt);
      const ref = db.doc(`account_security_challenges/${uid}`);
      await db.runTransaction(async (tx) => {
        const c = (await tx.get(ref)).data() || {};
        const latest = (await tx.get(stateRef(uid))).data();
        if (!latest?.locked || latest.recovering) {
          fail("failed-precondition", "帳號正在復原，請稍後再試。");
        }
        const recent = (c.recent || []).filter((t) => now() - t < 3600000);
        const block = email.resendBlocker(c.lastSentAt, recent, now());
        if (block) fail("resource-exhausted", block);
        tx.set(ref, {id, salt, codeHash, attempts: 0, used: false,
          delivered: false, lockedAt: latest.lockedAt,
          expiresAt: now() + 300000, lastSentAt: now(),
          recent: [...recent, now()]});
      });
      try {
        await send({to: mailbox, subject: "PetNest 帳號解鎖驗證碼",
          text: `你的帳號解鎖驗證碼：${code}\n5 分鐘內有效，僅能使用一次。` +
          "\n請在 PetNest 帳號復原頁輸入，並設定新密碼。" +
          "\n請勿向任何人提供驗證碼；若非本人申請，請忽略此信並聯絡客服。"});
      } catch (_) {
        fail("unavailable", "驗證信暫時無法寄送，帳號仍保持鎖定，請稍後重試。");
      }
      await db.runTransaction(async (tx) => {
        const c = (await tx.get(ref)).data();
        if (c?.id !== id) fail("aborted", "請使用最新一封驗證信。");
        tx.update(ref, {delivered: true});
      });
      return {challengeId: id, retryAfterSeconds: 60};
    }
    if (data.action !== "verify" || !eligible ||
        !/^[a-f0-9]{64}$/.test(String(data.challengeId || "")) ||
        !/^\d{6}$/.test(String(data.code || ""))) {
      fail("invalid-argument", "復原資料或驗證碼無效。");
    }
    const password = String(data.newPassword || "");
    if (password.length < 12 || password.length > 128) {
      fail("invalid-argument", "新密碼請使用 12 至 128 個字元。");
    }
    const ref = db.doc(`account_security_challenges/${uid}`);
    const first = (await ref.get()).data();
    if (!first) fail("invalid-argument", "驗證碼無效。");
    const candidate = await email.hashCode(data.code, first.salt);
    const failure = await db.runTransaction(async (tx) => {
      const c = (await tx.get(ref)).data();
      const state = (await tx.get(stateRef(uid))).data();
      if (!state?.locked || state.recovering || !c ||
          c.id !== data.challengeId || c.lockedAt !== state.lockedAt ||
          c.used || !c.delivered || c.expiresAt <= now() || c.attempts >= 5) {
        return "驗證碼已失效，請重新申請。";
      }
      if (!email.hashesMatch(candidate, c.codeHash)) {
        tx.update(ref, {attempts: c.attempts + 1});
        return "驗證碼不正確，請確認最新一封信。";
      }
      tx.update(ref, {used: true});
      tx.update(stateRef(uid), {recovering: true});
      return null;
    });
    if (failure) fail("permission-denied", failure);
    try {
      // Do not enable an administratively disabled account. Federated users
      // gain an email/password recovery credential; external accounts must
      // separately be secured at Google/Apple.
      await auth.updateUser(uid, {email: mailbox, emailVerified: true, password});
      await auth.revokeRefreshTokens(uid);
      await stateRef(uid).update({locked: false, recovering: false, sessions: {},
        minAuthTime: Math.ceil(now() / 1000) * 1000, recoveredAt: now(),
        updatedAt: now()});
    } catch (_) {
      await stateRef(uid).update({recovering: false});
      fail("unavailable", "復原未完成，帳號仍保持鎖定，請重新申請驗證碼。");
    }
    return {status: "recovered"};
  }
  async function end(request) {
    const a = await identity(request);
    const ref = stateRef(a.uid);
    await db.runTransaction(async (tx) => {
      const s = (await tx.get(ref)).data();
      if (!s || s.locked || !activeSession(s, a.token)) return;
      const device = a.token.petnestDevice;
      const current = s.sessions[device];
      const sessions = {...s.sessions};
      delete sessions[device];
      tx.update(ref, {sessions, updatedAt: now()});
      tx.update(db.doc(`account_security_tickets/${current.ticketHash}`), {revoked: true});
    });
    return {status: "ended"};
  }
  return {session, lock, recover, end};
}
module.exports = {activeSession, requireAccountAccess, createAccountSecurity};
