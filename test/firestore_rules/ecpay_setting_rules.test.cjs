const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const {initializeTestEnvironment,assertFails,assertSucceeds}=require('@firebase/rules-unit-testing');
const {doc,getDoc,setDoc,collection,getDocs}=require('firebase/firestore');
let env;
test.before(async()=>{
 if(process.env.FIRESTORE_EMULATOR_HOST!=='127.0.0.1:8198') throw Error('Requires isolated emulator');
 env=await initializeTestEnvironment({projectId:'demo-petnest-ecpay-rules',firestore:{host:'127.0.0.1',port:8198,rules:fs.readFileSync(process.env.ECPAY_RULES_FILE,'utf8')}});
 await env.withSecurityRulesDisabled(async c=>{
  await setDoc(doc(c.firestore(),'platform_settings/payment'),{enabled:true,ecpayEnabled:true});
  await setDoc(doc(c.firestore(),'payment_credentials/test'),{hashKey:'local dummy'});
 });
});
test.after(async()=>{if(env)await env.cleanup();});
test('登入會員可讀平台公開開關，匿名與其他設定拒絕',async()=>{
 const user=env.authenticatedContext('customer').firestore();
 assert.equal((await assertSucceeds(getDoc(doc(user,'platform_settings/payment')))).data().enabled,true);
 await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(),'platform_settings/payment')));
 await assertFails(getDoc(doc(user,'platform_settings/other')));
});
test('公開開關不可列舉或由會員修改，憑證不可讀',async()=>{
 const user=env.authenticatedContext('customer').firestore();
 await assertFails(getDocs(collection(user,'platform_settings')));
 await assertFails(setDoc(doc(user,'platform_settings/payment'),{enabled:false}));
 await assertFails(getDoc(doc(user,'payment_credentials/test')));
});
