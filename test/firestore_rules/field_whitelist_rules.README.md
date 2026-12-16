# Firestore field whitelist regression tests

Run from the repository root (Node.js, Firebase CLI and Java required):

```powershell
npm install --prefix test/firestore_rules
firebase emulators:exec --project demo-petnest-whitelist --config firebase.field-whitelist-test.json --only firestore "node --test test/firestore_rules/field_whitelist_rules.test.cjs"
```

The dedicated configuration starts only a local Firestore Emulator on 127.0.0.1:8189.
The demo project does not access production data. The test refuses to run without
FIRESTORE_EMULATOR_HOST and loads the actual repository firestore.rules.
Do not run another test suite against the same emulator concurrently: each case
clears the emulator data and seeds its own fixtures with rules disabled.

19 cases cover member blacklist deletion/modification, unknown update/create
fields, the complete customer registration payload, ordinary profile edits,
owner/staff updates, review edits/replies and notification read updates.

The registration fixture mirrors MemberService.ensureMember's creation map in
lib/core/services/member_service.dart and the spread returned by
lib/core/services/member_search_fields.dart. Its 30 fields are:

```text
userId, email, name, phone, address, emergencyContact,
avatarUrl, avatarStoragePath, petCount, bookingCount, tags,
blacklisted, blacklistReason, createdAt, updatedAt, lastLoginAt,
lastBookingAt, isBlocked, nameNormalized, namePrefixes, phoneDigits,
phoneLast4, phoneLast5, phoneSuffixes, emailNormalized, isArchived,
isMerged, isBlacklisted, isVip, memberSource
```

`managerGrantValid` (lines 562–565) intentionally retains changedKeys():
it compares maps against a baseline containing every known permission set to
false, rather than restricting a document update. changedKeys() identifies
present permissions whose value differs from false; addedKeys() accounts for
keys outside the baseline. Missing baseline keys mean disabled permissions.
Using affectedKeys() there would include removed/missing keys, potentially
treating absent permissions as permissions the manager possesses or requests.
This is a different use from the four document-update field whitelists.
