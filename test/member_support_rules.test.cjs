const fs = require('node:fs');
const path = require('node:path');
const {test,before,after} = require('node:test');
const {initializeTestEnvironment,assertSucceeds,assertFails} = require('./firestore_rules/node_modules/@firebase/rules-unit-testing');
const {doc,setDoc,getDoc,updateDoc,collection,query,where,getDocs,serverTimestamp} = require('./firestore_rules/node_modules/firebase/firestore');
const {ref,uploadBytes,getBytes} = require('./firestore_rules/node_modules/firebase/storage');
let env;
const root='7FNrECQeqAca9Vu8lBBzTSdcJcg1';
const payload=(user='alice')=>({source:'member',userId:user,userName:'Customer',userEmail:'customer@example.test',shopId:'SHOP',category:'異常回報',title:'畫面異常回報',content:'這是測試用的操作異常說明內容',status:'open',imageUrls:[],imageCount:0,lastMessage:'這是測試用的操作異常說明內容',lastSenderType:'member',createdAt:serverTimestamp(),updatedAt:serverTimestamp()});
const db=(uid)=>env.authenticatedContext(uid,{firebase:{sign_in_provider:'password'}}).firestore();
before(async()=>{
 env=await initializeTestEnvironment({projectId:'demo-member-contact-review',firestore:{host:'127.0.0.1',port:8294,rules:fs.readFileSync(path.join(__dirname,'../firestore.rules'),'utf8')},storage:{host:'127.0.0.1',port:9294,rules:fs.readFileSync(path.join(__dirname,'../storage.rules'),'utf8')}});
 await env.withSecurityRulesDisabled(async c=>{
  await setDoc(doc(c.firestore(),'shop_members/SHOP_owner'),{role:'owner'});
  await setDoc(doc(c.firestore(),'platform_contact_requests/owner-case'),{source:'shop_owner',shopId:'SHOP',userId:'owner',status:'open'});
 });
});
after(async()=>{if(env)await env.cleanup()});
test('member creates own case and lists it; strangers, shop staff and anonymous cannot read',async()=>{
 await assertSucceeds(setDoc(doc(db('alice'),'platform_contact_requests/private'),payload()));
 await assertSucceeds(getDocs(query(collection(db('alice'),'platform_contact_requests'),where('userId','==','alice'),where('source','==','member'))));
 await assertFails(getDoc(doc(db('bob'),'platform_contact_requests/private')));
 await assertFails(getDoc(doc(db('owner'),'platform_contact_requests/private')));
 await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(),'platform_contact_requests/private')));
 await assertSucceeds(getDoc(doc(db(root),'platform_contact_requests/private')));
});
test('anonymous cannot create, and customer cannot impersonate another member or platform',async()=>{
 await assertFails(setDoc(doc(env.authenticatedContext('guest',{firebase:{sign_in_provider:'anonymous'}}).firestore(),'platform_contact_requests/guest'),payload('guest')));
 await assertFails(setDoc(doc(db('bob'),'platform_contact_requests/spoof'),payload('alice')));
 await assertFails(setDoc(doc(db('alice'),'platform_contact_requests/spoof-platform'),{...payload(),source:'platform'}));
});
test('member cannot change ownership, status or source; own attachment summary is allowed',async()=>{
 await assertSucceeds(updateDoc(doc(db('alice'),'platform_contact_requests/private'),{imageUrls:['https://example.test/image.png'],imageCount:1}));
 for(const change of [{userId:'bob'},{status:'closed'},{source:'shop_owner'}])await assertFails(updateDoc(doc(db('alice'),'platform_contact_requests/private'),change));
});
test('member and platform can reply, strangers and forged sender types cannot',async()=>{
 const msg=(uid,type)=>({senderUid:uid,senderType:type,message:'這是案件回覆',createdAt:serverTimestamp(),imageUrls:[]});
 await assertSucceeds(setDoc(doc(db('alice'),'platform_contact_requests/private/messages/a'),msg('alice','member')));
 await assertSucceeds(setDoc(doc(db(root),'platform_contact_requests/private/messages/p'),msg(root,'platform')));
 await assertSucceeds(getDocs(collection(db('alice'),'platform_contact_requests/private/messages')));
 await assertFails(setDoc(doc(db('alice'),'platform_contact_requests/private/messages/f'),msg('alice','platform')));
 await assertFails(getDocs(collection(db('bob'),'platform_contact_requests/private/messages')));
});
test('member uploads own images; other members and shop staff cannot read them',async()=>{
 const alice=env.authenticatedContext('alice',{firebase:{sign_in_provider:'password'}});
 const target=ref(alice.storage(),'platform_contact_requests/private/image.png');
 await assertSucceeds(uploadBytes(target,new Uint8Array([137,80,78,71]),{contentType:'image/png'}));
 await assertSucceeds(getBytes(target));
 await assertFails(getBytes(ref(env.authenticatedContext('bob').storage(),'platform_contact_requests/private/image.png')));
 await assertFails(getBytes(ref(env.authenticatedContext('owner').storage(),'platform_contact_requests/private/image.png')));
 await assertFails(uploadBytes(ref(alice.storage(),'platform_contact_requests/private/not-image.txt'),new Uint8Array([1]),{contentType:'text/plain'}));
});
test('closed cases reject member replies and uploads; owner legacy case remains usable',async()=>{
 await assertSucceeds(updateDoc(doc(db(root),'platform_contact_requests/private'),{status:'closed'}));
 await assertFails(setDoc(doc(db('alice'),'platform_contact_requests/private/messages/closed'),{senderUid:'alice',senderType:'member',message:'closed'}));
 const alice=env.authenticatedContext('alice');
 await assertFails(uploadBytes(ref(alice.storage(),'platform_contact_requests/private/closed.png'),new Uint8Array([1]),{contentType:'image/png'}));
 await assertSucceeds(getDoc(doc(db('owner'),'platform_contact_requests/owner-case')));
 await assertSucceeds(setDoc(doc(db('owner'),'platform_contact_requests/owner-case/messages/o'),{senderUid:'owner',senderType:'shop_owner',message:'店主回覆'}));
});

test('account security lock still blocks case reads, creation and attachment uploads',async()=>{
 await env.withSecurityRulesDisabled(async c=>{
  await setDoc(doc(c.firestore(),'account_security/locked-member'),{locked:true});
  await setDoc(doc(c.firestore(),'platform_contact_requests/locked-case'),payload('locked-member'));
 });
 await assertFails(getDoc(doc(db('locked-member'),'platform_contact_requests/locked-case')));
 await assertFails(setDoc(doc(db('locked-member'),'platform_contact_requests/locked-new'),payload('locked-member')));
 const locked=env.authenticatedContext('locked-member',{firebase:{sign_in_provider:'password'}});
 await assertFails(uploadBytes(ref(locked.storage(),'platform_contact_requests/locked-case/blocked.png'),new Uint8Array([1]),{contentType:'image/png'}));
});
