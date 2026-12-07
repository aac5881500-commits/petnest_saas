const test = require('node:test');
const assert = require('node:assert/strict');

const host = process.env.FIRESTORE_EMULATOR_HOST;
if (!host || !/^127\.0\.0\.1:\d+$/.test(host)) {
  throw new Error('Use a local FIRESTORE_EMULATOR_HOST for this test');
}
const project = 'demo-booking-cancel';
const base = 'http://' + host + '/v1/projects/' + project + '/databases/(default)/documents/';
const encode = (value) => Buffer.from(JSON.stringify(value)).toString('base64url');
const customerToken = encode({alg: 'none', typ: 'JWT'}) + '.' + encode({
  sub: 'customer', user_id: 'customer', aud: project,
  iss: 'https://securetoken.google.com/' + project,
  iat: 1700000000, exp: 4102444800,
  firebase: {sign_in_provider: 'custom'},
}) + '.';

function field(value) {
  if (typeof value === 'boolean') return {booleanValue: value};
  if (typeof value === 'number') return {integerValue: String(value)};
  if (Array.isArray(value)) return {arrayValue: {values: value.map(field)}};
  if (value && typeof value === 'object') {
    return {mapValue: {fields: fields(value)}};
  }
  return {stringValue: value};
}
function fields(value) {
  return Object.fromEntries(Object.entries(value).map(([key, entry]) => [key, field(entry)]));
}
async function patch(path, data, token, mask = '') {
  const response = await fetch(base + path + mask, {
    method: 'PATCH',
    headers: {'Authorization': 'Bearer ' + token, 'Content-Type': 'application/json'},
    body: JSON.stringify({fields: fields(data)}),
  });
  return {status: response.status, body: await response.text()};
}
const cases = [
  ['unpaid', {}, 200],
  ['reviewing', {depositStatus: 'pending_review'}, 403],
  ['confirmed', {depositStatus: 'confirmed'}, 403],
  ['paidFlag', {depositPaid: true}, 403],
  ['paidAmount', {paidAmount: 500}, 403],
  ['legacyPaid', {paymentPaidAmount: 500}, 403],
  ['rejectedProof', {depositStatus: 'unpaid', paymentProofs: [{status: 'rejected'}]}, 403],
  ['submitted', {depositSubmittedAt: '2026-12-05'}, 403],
  ['legacyImage', {transferImageUrl: 'https://example.test/proof'}, 403],
];
for (const [name, evidence, expected] of cases) {
  test('customer direct cancellation ' + name, async () => {
    const path = 'bookings/cancellation-' + name;
    const seed = await patch(path, {
      userId: 'customer', shopId: 'testshop', status: 'pending',
      reviewed: false, ...evidence,
    }, 'owner');
    assert.equal(seed.status, 200, seed.body);
    const result = await patch(path, {
      status: 'cancelled', cancelBy: 'customer', cancelReason: 'test',
    }, customerToken,
    '?updateMask.fieldPaths=status&updateMask.fieldPaths=cancelBy&updateMask.fieldPaths=cancelReason');
    assert.equal(result.status, expected, result.body);
  });
}
