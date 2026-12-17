// Run from the repository root with firebase emulators:exec (see README).
const test = require('node:test');
const fs = require('node:fs');
const path = require('node:path');
const {initializeTestEnvironment, assertFails, assertSucceeds} = require('@firebase/rules-unit-testing');
const {doc, setDoc, updateDoc, deleteField, serverTimestamp} = require('firebase/firestore');
let env;
const memberPath = 'shops/shopA/members/customer';
function member() {
  return {
    userId: 'customer', email: 'cat@example.com', name: 'Cat', phone: '0912345678',
    address: '', emergencyContact: {}, avatarUrl: '', avatarStoragePath: '',
    petCount: 0, bookingCount: 0, tags: [], blacklisted: false, blacklistReason: '',
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    lastLoginAt: serverTimestamp(), lastBookingAt: serverTimestamp(), isBlocked: false,
    nameNormalized: 'cat', namePrefixes: ['c', 'ca', 'cat'], phoneDigits: '0912345678',
    phoneLast4: '5678', phoneLast5: '45678', phoneSuffixes: ['5678', '45678', '345678', '2345678', '12345678'],
    emailNormalized: 'cat@example.com', isArchived: false, isMerged: false,
    isBlacklisted: false, isVip: false, memberSource: 'app',
  };
}
function db(uid = 'customer') { return env.authenticatedContext(uid).firestore(); }
test.before(async () => {
  if (!process.env.FIRESTORE_EMULATOR_HOST) throw Error('Firestore Emulator is required');
  env = await initializeTestEnvironment({projectId: 'demo-petnest-whitelist',
    firestore: {rules: fs.readFileSync(path.join(__dirname, '../../firestore.rules'), 'utf8')}});
});
test.after(async () => { if (env) await env.cleanup(); });
test.beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async c => {
    const store = c.firestore();
    await setDoc(doc(store, 'shops/shopA'), {ownerUid: 'owner'});
    for (const [uid, role] of [['owner', 'owner'], ['staff', 'staff']]) {
      await setDoc(doc(store, `shop_members/shopA_${uid}`), {uid, shopId: 'shopA', role, permissions: {}});
    }
    await setDoc(doc(store, memberPath), {...member(), blacklisted: true, isBlocked: true});
    await setDoc(doc(store, 'reviews/reviewA'), {userId: 'customer', shopId: 'shopA', content: 'Review', imageUrls: [], rating: 5});
    await setDoc(doc(store, 'notifications/noticeA'), {userId: 'customer', isRead: false, title: 'Notice'});
  });
});
for (const field of ['blacklisted', 'isBlocked']) {
  test(`customer cannot remove ${field}`, async () => {
    await assertFails(updateDoc(doc(db(), memberPath), {[field]: deleteField()}));
  });
  test(`customer cannot clear ${field}`, async () => {
    await assertFails(updateDoc(doc(db(), memberPath), {[field]: false}));
  });
}
test('customer cannot add an unknown member field', async () => {
  await assertFails(updateDoc(doc(db(), memberPath), {unexpected: true}));
});
test('customer can update name and phone while blacklisted', async () => {
  await assertSucceeds(updateDoc(doc(db(), memberPath), {name: 'New name', phone: '0987654321'}));
});
test('customer can create the full App registration payload', async () => {
  await env.withSecurityRulesDisabled(async c => {
    const {deleteDoc} = require('firebase/firestore');
    await deleteDoc(doc(c.firestore(), memberPath));
  });
  await assertSucceeds(setDoc(doc(db(), memberPath), member()));
});
test('customer cannot create with an unknown field', async () => {
  await assertFails(setDoc(doc(db('newCustomer'), 'shops/shopA/members/newCustomer'),
    {...member(), userId: 'newCustomer', unexpected: true}));
});
for (const uid of ['owner', 'staff']) {
  test(`${uid} can update membership and blacklist fields`, async () => {
    await assertSucceeds(updateDoc(doc(db(uid), memberPath), {blacklisted: false, isBlocked: false, staffNote: 'Updated'}));
  });
}
for (const [uid, patch, forbidden] of [
  ['customer', {content: 'Edited'}, 'rating'],
  ['staff', {reply: 'Thanks', replyBy: 'staff'}, 'userId'],
]) {
  test(`${uid} can update allowed review fields`, async () => {
    await assertSucceeds(updateDoc(doc(db(uid), 'reviews/reviewA'), patch));
  });
  test(`${uid} cannot add review fields`, async () => {
    await assertFails(updateDoc(doc(db(uid), 'reviews/reviewA'), {...patch, unexpected: true}));
  });
  test(`${uid} cannot remove protected review fields`, async () => {
    await assertFails(updateDoc(doc(db(uid), 'reviews/reviewA'), {...patch, [forbidden]: deleteField()}));
  });
}
test('customer can mark a notification as read', async () => {
  await assertSucceeds(updateDoc(doc(db(), 'notifications/noticeA'), {isRead: true, readAt: serverTimestamp()}));
});
test('customer cannot add notification fields', async () => {
  await assertFails(updateDoc(doc(db(), 'notifications/noticeA'), {unexpected: true}));
});
test('customer cannot remove notification content', async () => {
  await assertFails(updateDoc(doc(db(), 'notifications/noticeA'), {title: deleteField()}));
});

// Match MemberService.ensureMember and MemberSearchFields.fromMember defaults.
async function createCustomer(patch = {}, omit = []) {
  const data = {...member(), userId: 'newCustomer', ...patch};
  for (const field of omit) delete data[field];
  return setDoc(doc(db('newCustomer'), 'shops/shopA/members/newCustomer'), data);
}
for (const [field, value] of [
  ['tags', ['vip']], ['tags', ['other']], ['isVip', true],
  ['bookingCount', 1], ['bookingCount', -1],
  ['isArchived', true], ['isMerged', true], ['isBlacklisted', true],
]) {
  test(`customer registration rejects ${field}=${JSON.stringify(value)}`, async () => {
    await assertFails(createCustomer({[field]: value}));
  });
}
const neutralFields = ['isVip', 'tags', 'bookingCount', 'isArchived', 'isMerged', 'isBlacklisted'];
for (const field of neutralFields) {
  test(`customer registration allows omitted ${field}`, async () => {
    await assertSucceeds(createCustomer({}, [field]));
  });
  test(`customer registration rejects null ${field}`, async () => {
    await assertFails(createCustomer({[field]: null}));
  });
}
test('customer registration allows all optional neutral fields omitted', async () => {
  await assertSucceeds(createCustomer({}, neutralFields));
});
test('customer can still synchronize bookingCount after booking submission', async () => {
  await assertSucceeds(updateDoc(doc(db(), memberPath), {bookingCount: 1}));
});
for (const field of ['tags', 'isVip']) {
  test(`customer cannot promote themselves via ${field} update`, async () => {
    await assertFails(updateDoc(doc(db(), memberPath), {[field]: field === 'tags' ? ['vip'] : true}));
  });
}
test('shop staff can still create a VIP member with non-default metadata', async () => {
  await assertSucceeds(setDoc(doc(db('staff'), 'shops/shopA/members/invited'), {
    ...member(), userId: 'invited', tags: ['vip'], isVip: true, bookingCount: 2,
    isArchived: true, isMerged: true, isBlacklisted: true,
  }));
});