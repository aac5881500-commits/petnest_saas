"use strict";
const {test, before, after} = require("node:test");
const {createRequire} = require("node:module");
const fs = require("node:fs");
const path = require("node:path");
const requireRules = createRequire(path.resolve(__dirname, "../../test/firestore_rules/package.json"));
const {initializeTestEnvironment, assertSucceeds, assertFails} = requireRules("@firebase/rules-unit-testing");
const {doc, setDoc, getDoc, updateDoc} = requireRules("firebase/firestore");
const {ref, uploadBytes, getBytes} = requireRules("firebase/storage");
let env;
const uid = "security-test-owner";
const claims = (id, device = "phone") => ({petnestSession: id,
  petnestDevice: device, email_verified: true, auth_time: 1807000000});
const state = (extra = {}) => ({locked: false, recoveryEmail: "test@example.com",
  sessions: {phone: {id: "phone-new"}, computer: {id: "computer"}}, ...extra});
async function seed(extra = {}) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), `account_security/${uid}`), state(extra));
    await setDoc(doc(ctx.firestore(), `users/${uid}`), {uid, email: "test@example.com", role: "user", status: "active"});
    await setDoc(doc(ctx.firestore(), `user_profiles/${uid}`), {uid, name: "Test"});
    await uploadBytes(ref(ctx.storage(), `pets/${uid}/security.jpg`),
      new Uint8Array([1, 2, 3]), {contentType: "image/jpeg"});
  });
}
before(async () => {
  env = await initializeTestEnvironment({projectId: "demo-petnest-account-security",
    firestore: {host: "127.0.0.1", port: 8288,
      rules: fs.readFileSync(path.resolve(__dirname, "../../firestore.rules"), "utf8")},
    storage: {host: "127.0.0.1", port: 9298,
      rules: fs.readFileSync(path.resolve(__dirname, "../../storage.rules"), "utf8")}});
});
after(async () => { if (env) await env.cleanup(); });

test("Firestore: active phone and computer can read own profile", async () => {
  await seed();
  for (const [id, device] of [["phone-new", "phone"], ["computer", "computer"]]) {
    const ctx = env.authenticatedContext(uid, claims(id, device));
    await assertSucceeds(getDoc(doc(ctx.firestore(), `users/${uid}`)));
    await assertSucceeds(updateDoc(doc(ctx.firestore(), `user_profiles/${uid}`), {name: "Updated"}));
  }
});
test("Firestore: displaced and original provider tokens cannot bypass session guard", async () => {
  await seed();
  for (const token of [claims("phone-old"), {email_verified: true}]) {
    const ctx = env.authenticatedContext(uid, token);
    await assertFails(getDoc(doc(ctx.firestore(), `users/${uid}`)));
    await assertFails(updateDoc(doc(ctx.firestore(), `user_profiles/${uid}`), {name: "Intruder"}));
  }
});
test("Firestore: locked user cannot read/write but can see own lock status", async () => {
  await seed({locked: true});
  const ctx = env.authenticatedContext(uid, claims("phone-new"));
  await assertFails(getDoc(doc(ctx.firestore(), `users/${uid}`)));
  await assertFails(updateDoc(doc(ctx.firestore(), `user_profiles/${uid}`), {name: "Intruder"}));
  await assertSucceeds(getDoc(doc(ctx.firestore(), `account_security/${uid}`)));
  await assertFails(updateDoc(doc(ctx.firestore(), `account_security/${uid}`), {locked: false}));
});
test("Firestore: other user and anonymous cannot read security state or OTP", async () => {
  await seed();
  for (const ctx of [env.authenticatedContext("other"), env.unauthenticatedContext()]) {
    await assertFails(getDoc(doc(ctx.firestore(), `account_security/${uid}`)));
    await assertFails(getDoc(doc(ctx.firestore(), `account_security_challenges/${uid}`)));
    await assertFails(setDoc(doc(ctx.firestore(), `account_security_tickets/forged`), {uid}));
  }
});
test("Firestore: unenrolled legacy account preserves its existing access", async () => {
  const legacy = "security-legacy";
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), `users/${legacy}`), {uid: legacy});
  });
  await assertSucceeds(getDoc(doc(env.authenticatedContext(legacy).firestore(), `users/${legacy}`)));
});
test("Storage: active phone and computer can read/write own pet image", async () => {
  await seed();
  for (const [id, device] of [["phone-new", "phone"], ["computer", "computer"]]) {
    const ctx = env.authenticatedContext(uid, claims(id, device));
    await assertSucceeds(getBytes(ref(ctx.storage(), `pets/${uid}/security.jpg`)));
    await assertSucceeds(uploadBytes(ref(ctx.storage(), `pets/${uid}/new.jpg`),
      new Uint8Array([1]), {contentType: "image/jpeg"}));
  }
});
test("Storage: displaced or locked token cannot read/write pet images", async () => {
  await seed();
  const ctx = env.authenticatedContext(uid, claims("phone-old"));
  await assertFails(getBytes(ref(ctx.storage(), `pets/${uid}/security.jpg`)));
  await seed({locked: true});
  const locked = env.authenticatedContext(uid, claims("phone-new"));
  await assertFails(getBytes(ref(locked.storage(), `pets/${uid}/security.jpg`)));
  await assertFails(uploadBytes(ref(locked.storage(), `pets/${uid}/new.jpg`),
    new Uint8Array([1]), {contentType: "image/jpeg"}));
});
test("Storage: enrolled staff can still read booking attachments and care previews", async () => {
  await seed();
  const booking = 'security-booking';
  const shop = 'security-shop';
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), `bookings/${booking}`), {
      userId: 'another-customer', shopId: shop, status: 'checked_in'});
    await setDoc(doc(ctx.firestore(), `shop_members/${shop}_${uid}`), {
      userId: uid, shopId: shop, role: 'owner'});
    await uploadBytes(ref(ctx.storage(), `booking_images/${booking}/proof.jpg`),
      new Uint8Array([1]), {contentType: 'image/jpeg'});
    await uploadBytes(ref(ctx.storage(), `daily_care_photos/${shop}/${booking}/r/2026-12-08/1/p/preview.jpg`),
      new Uint8Array([1]), {contentType: 'image/jpeg'});
  });
  const ctx = env.authenticatedContext(uid, claims('phone-new'));
  await assertSucceeds(getBytes(ref(ctx.storage(), `booking_images/${booking}/proof.jpg`)));
  await assertSucceeds(getBytes(ref(ctx.storage(), `daily_care_photos/${shop}/${booking}/r/2026-12-08/1/p/preview.jpg`)));
});
test("Storage: enrolled customer can read their valid care preview", async () => {
  await seed();
  const booking = 'security-customer-booking';
  const shop = 'security-customer-shop';
  const photo = 'security-photo';
  const photoPath = `daily_care_photos/${shop}/${booking}/r/2026-12-08/1/${photo}/preview.jpg`;
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), `bookings/${booking}`), {
      userId: uid, shopId: shop, status: 'checked_in'});
    await setDoc(doc(ctx.firestore(), `shops/${shop}`), {ownerUid: 'other-owner'});
    await setDoc(doc(ctx.firestore(), `daily_care_photos/${photo}`), {
      bookingId: booking, shopId: shop});
    await uploadBytes(ref(ctx.storage(), photoPath), new Uint8Array([1]), {contentType: 'image/jpeg'});
  });
  await assertSucceeds(getBytes(ref(env.authenticatedContext(uid, claims('phone-new')).storage(), photoPath)));
});
