const test=require('node:test');
const assert=require('node:assert/strict');
const Module=require('node:module');
const realAdmin=require('firebase-admin');
const realUtils=require('../daycare/daycare_utils');
const originalLoad=Module._load;
let booking,updates;
const fakeFirestore=()=>({collection:()=>({doc:()=>({id:'b'})}),
  runTransaction:async(run)=>run({get:async()=>({exists:true,data:()=>booking}),update:(_ref,patch)=>{updates.push(patch);booking={...booking,...patch};}})});
fakeFirestore.Timestamp=realAdmin.firestore.Timestamp;
fakeFirestore.FieldValue=realAdmin.firestore.FieldValue;
Module._load=function(id,parent,isMain){
  if(id==='firebase-admin')return {...realAdmin,firestore:fakeFirestore};
  if(id.endsWith('daycare_utils'))return {...realUtils,hasShopPermission:async(_shop,uid)=>uid==='staff',isRootAdmin:(uid)=>uid==='root'};
  return originalLoad.call(this,id,parent,isMain);
};
const {appendBookingPaymentProof,initialCorrectionUpdate,reviseInitialProofs}=require('./append_booking_payment_proof');
Module._load=originalLoad;
const call=(uid,data)=>appendBookingPaymentProof.run({auth:uid?{uid,token:{}}:null,data:{bookingId:'b',purpose:'deposit',...data}});
const base=()=>({shopId:'s',userId:'customer',status:'pending',paymentMethod:'transfer',
  totalPrice:3400,depositAmount:610,paidAmount:0,depositStatus:'pending_review',paymentProofs:[
    {proofId:'old',purpose:'deposit',imageUrl:'old-url',storagePath:'old-path',last5:'12345'}]});
test.beforeEach(()=>{booking=base();updates=[];});
test('customer cannot request correction and strangers cannot append',async()=>{
  await assert.rejects(call('customer',{action:'request_correction',reason:'wrong',expectedProofId:'old'}),e=>e.code==='permission-denied');
  await assert.rejects(call('stranger',{imageUrl:'new',storagePath:'new-path'}),e=>e.code==='permission-denied');
  assert.equal(updates.length,0);
});
test('staff correction preserves old photo and money, requires new image to resubmit',async()=>{
  await call('staff',{action:'request_correction',reason:'wrong image',expectedProofId:'old'});
  assert.equal(booking.depositStatus,'needs_correction');assert.equal(booking.paymentProofCorrectionReason,'wrong image');
  assert.equal(booking.paymentProofs[0].imageUrl,'old-url');assert.equal(booking.paidAmount,0);
  await assert.rejects(call('customer',{last5:'55555'}),/重新選擇/);
  await call('customer',{imageUrl:'new-url',storagePath:'new-path',proofId:'new',last5:'55555'});
  assert.equal(booking.depositStatus,'pending_review');assert.equal(booking.paymentProofCorrectionReason,'');
  assert.equal(booking.paymentProofs.length,2);assert.equal(booking.paymentProofs[0].reviewStatus,'superseded');
  assert.equal(booking.paymentProofs[0].imageUrl,'old-url');assert.equal(booking.paymentProofs[1].imageUrl,'new-url');
  assert.equal(booking.paidAmount,0);assert.equal(booking.depositAmount,610);
});
test('pending customer reupload is append-only and idempotent',async()=>{
  const data={imageUrl:'new-url',storagePath:'new-path',proofId:'new'};
  await call('customer',data);await call('customer',data);
  assert.equal(booking.paymentProofs.length,2);assert.equal(updates.length,1);
  assert.equal(booking.paymentProofs[0].imageUrl,'old-url');
});
test('confirmation winning race blocks correction and customer resubmission',async()=>{
  booking={...base(),depositStatus:'confirmed',depositPaid:true,paidAmount:610};
  await assert.rejects(call('staff',{action:'request_correction',reason:'wrong',expectedProofId:'old'}),/已確認/);
  await assert.rejects(call('customer',{imageUrl:'new-url',storagePath:'new-path'}),/已確認/);
  assert.equal(updates.length,0);assert.equal(booking.paidAmount,610);
});
test('stale owner dialog cannot reject a newly resubmitted proof',()=>{
  const changed={...base(),paymentProofs:[...base().paymentProofs,{proofId:'new',purpose:'deposit'}]};
  assert.throws(()=>initialCorrectionUpdate(changed,{reason:'wrong',expectedProofId:'old',uid:'staff',at:'now'}),e=>e.code==='aborted');
});
test('confirmed and unrelated balance proof history remains untouched',()=>{
  const old=[{proofId:'paid',purpose:'deposit',confirmedAt:'then'}, {proofId:'balance',purpose:'balance'},
    {proofId:'pending',purpose:'full',imageUrl:'original'}];
  const next=reviseInitialProofs(old,'full','new');
  assert.deepEqual(next.slice(0,2),old.slice(0,2));assert.equal(next[2].replacedBy,'new');
  assert.equal(old[2].reviewStatus,undefined);
});
