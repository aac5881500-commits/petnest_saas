const test=require('node:test');
const fs=require('node:fs');
const path=require('node:path');
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const {doc,setDoc}=require('firebase/firestore');
const {ref,uploadBytes}=require('firebase/storage');
let env;
const bytes=new Uint8Array([255,216,255,217]);
test.before(async()=>{env=await initializeTestEnvironment({projectId:'demo-care-photo-repair',firestore:{rules:fs.readFileSync(path.resolve(__dirname,'../../firestore.rules'),'utf8')},storage:{rules:fs.readFileSync(path.resolve(__dirname,'../../storage.rules'),'utf8')}});});
test.after(async()=>{await env?.cleanup();});
async function seed(id,extra={}){await env.withSecurityRulesDisabled(async(c)=>{
 await setDoc(doc(c.firestore(),'shops/shopA'),{ownerUid:'owner'});
 await setDoc(doc(c.firestore(),'shop_members/shopA_staff'),{shopId:'shopA',uid:'staff',role:'staff',permissions:{manage_bookings:true}});
 await setDoc(doc(c.firestore(),`bookings/${id}`),{shopId:'shopA',userId:'customer',status:'checked_in',...extra});
});}
function put(uid,id,file='preview.jpg',shop='shopA',contentType='image/jpeg'){
 return uploadBytes(ref(env.authenticatedContext(uid).storage(),`daily_care_photos/${shop}/${id}/roomA/2026-12-01/0/photo-${id}/${file}`),bytes,{contentType});
}
test('owner and permitted staff upload both variants without optional settlement fields',async()=>{
 await seed('legacy');
 for(const uid of ['owner','staff'])for(const file of ['preview.jpg','download.jpg'])await assertSucceeds(put(uid,'legacy',file));
});
test('explicit unlocked settlement fields permit upload',async()=>{
 await seed('unlocked',{settlementConfirmed:false,settledAt:null});await assertSucceeds(put('owner','unlocked'));
});
test('checked out cancelled completed and settled orders remain denied',async()=>{
 for(const status of ['checked_out','cancelled','completed','confirmed']){await seed(status,{status});await assertFails(put('owner',status));}
 await seed('settled',{settlementConfirmed:true});await assertFails(put('owner','settled'));
 await seed('settledAt',{settledAt:new Date()});await assertFails(put('owner','settledAt'));
});
test('customer foreign shop and non image remain denied',async()=>{
 await seed('secure');await assertFails(put('customer','secure'));await assertFails(put('other','secure'));await assertFails(put('owner','secure','preview.jpg','shopB'));await assertFails(put('owner','secure','preview.jpg','shopA','text/plain'));
});
