const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const {initializeTestEnvironment, assertFails, assertSucceeds} = require('@firebase/rules-unit-testing');
const {doc, setDoc} = require('firebase/firestore');
const {ref, uploadBytes, deleteObject, getBytes} = require('firebase/storage');
const root = '7FNrECQeqAca9Vu8lBBzTSdcJcg1';
const removedRoot = 'LTk2AdDOAIVGhlkt97fnbD5TXIf1';
const file = 'booking_images/bookingA/original.jpg';
const jpeg = new Uint8Array([0xff, 0xd8, 0xff, 0xd9]);
let env;
function object(uid, name = file) {
  return ref((uid ? env.authenticatedContext(uid) : env.unauthenticatedContext()).storage(), name);
}
function upload(uid, name = file, bytes = new Uint8Array([0xff, 0xd8, 0x01, 0xff, 0xd9]), contentType = 'image/jpeg') {
  return uploadBytes(object(uid, name), bytes, {contentType});
}
test.before(async () => {
  if (!process.env.FIRESTORE_EMULATOR_HOST || !process.env.FIREBASE_STORAGE_EMULATOR_HOST) {
    throw Error('Firestore and Storage Emulators are required');
  }
  env = await initializeTestEnvironment({projectId: 'demo-petnest-proof',
    firestore: {rules: fs.readFileSync(path.join(__dirname, '../../firestore.rules'), 'utf8')},
    storage: {rules: fs.readFileSync(path.join(__dirname, '../../storage.rules'), 'utf8')},
  });
});
test.after(async () => { if (env) await env.cleanup(); });
test.beforeEach(async () => {
  await env.clearStorage();
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async c => {
    const db = c.firestore();
    await setDoc(doc(db, 'shops/shopA'), {ownerUid: 'owner'});
    await setDoc(doc(db, 'bookings/bookingA'), {shopId: 'shopA', userId: 'customer'});
    for (const [uid, shopId, role] of [['owner', 'shopA', 'owner'], ['staff', 'shopA', 'staff'], ['otherStaff', 'shopB', 'staff']]) {
      await setDoc(doc(db, `shop_members/${shopId}_${uid}`), {uid, shopId, role, permissions: {}});
    }
    await uploadBytes(ref(c.storage(), file), jpeg, {contentType: 'image/jpeg'});
  });
});
test('customer can read own proof', async () => {
  await assertSucceeds(getBytes(object('customer')));
});
test('customer can create a new timestamped proof', async () => {
  await assertSucceeds(upload('customer', 'booking_images/bookingA/1797426000000.jpg'));
});
test('customer cannot overwrite an existing proof', async () => {
  await assertFails(upload('customer'));
});
test('customer cannot delete an existing proof', async () => {
  await assertFails(deleteObject(object('customer')));
});
for (const uid of ['owner', 'staff', root]) {
  test(`${uid} can overwrite a proof`, async () => { await assertSucceeds(upload(uid)); });
  test(`${uid} can delete a proof`, async () => { await assertSucceeds(deleteObject(object(uid))); });
}
for (const uid of ['otherCustomer', 'otherStaff', removedRoot, null]) {
  test(`${uid || 'anonymous'} cannot create another customer's proof`, async () => {
    await assertFails(upload(uid, 'booking_images/bookingA/new.jpg'));
  });
  test(`${uid || 'anonymous'} cannot overwrite a proof`, async () => { await assertFails(upload(uid)); });
  test(`${uid || 'anonymous'} cannot delete a proof`, async () => { await assertFails(deleteObject(object(uid))); });
}
test('customer cannot upload a non-image', async () => {
  await assertFails(upload('customer', 'booking_images/bookingA/text.txt', jpeg, 'text/plain'));
});
test('customer cannot upload an image over 5 MB', async () => {
  await assertFails(upload('customer', 'booking_images/bookingA/large.jpg', new Uint8Array(5 * 1024 * 1024 + 1)));
});
test('staff overwrite must still be an image', async () => {
  await assertFails(upload('staff', file, jpeg, 'text/plain'));
});
test('staff overwrite must still be at most 5 MB', async () => {
  await assertFails(upload('staff', file, new Uint8Array(5 * 1024 * 1024 + 1)));
});
