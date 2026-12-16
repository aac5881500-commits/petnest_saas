# Booking payment proof Storage rules tests

From the repository root, with Node.js, Firebase CLI and Java available:

```powershell
npm install --prefix test/storage_rules
firebase emulators:exec --project demo-petnest-proof --config firebase.booking-proof-test.json --only "firestore,storage" "node --test test/storage_rules/booking_proof_rules.test.cjs"
```

These tests load the actual firestore.rules and storage.rules into local
emulators (Firestore 8189, Storage 9299), using a demo project with no production
access. Both emulators are required because Storage rules read booking and shop
membership documents. Each case clears local fixtures; run this suite alone.

Coverage: customer create/read allowed, overwrite/delete denied; shop owner,
staff and the retained root admin can overwrite/delete; unrelated customers,
staff from another shop, the removed root UID and anonymous users are denied.
Creation and overwrite retain image and 5 MB limits.

Customer flow inspection: lib/features/booking/pages/booking_detail_page.dart
already uploads booking_images/{bookingId}/{millisecondsSinceEpoch}.jpg.
Selecting a replacement clears only the pending local state; the next upload
creates a new timestamped object. Retrying a pending submission reuses its
uploaded URL without uploading again. The delete action only displays the
"cannot delete payment evidence" dialog. No customer Dart changes are needed.

The removed root UID loses the blanket Storage admin grant; if it independently
qualifies as a booking customer or shop member, ordinary role rules still apply.

Upload requests can be evaluated as create even when the target already exists.
The create rule therefore explicitly requires resource == null for customer
uploads, with a separate canManageProof branch for shop staff/root replacement.
The overwrite tests upload different bytes from the seeded original.
