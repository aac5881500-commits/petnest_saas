const test=require('node:test');
const assert=require('node:assert/strict');
const {customerScheduleError}=require('./customer_schedule_cutoff');
const now=Date.parse('2026-12-05T21:00:00+08:00');
const booking=(date,time)=>({addons:[{type:'daily_timed',id:'play',name:'play',selections:[{petId:'p',dates:[{date,slotIds:['s'],slotLabels:[time]}]}]}]});
const medication=(dates)=>({request:{preferences:[{petId:'p',dates}]}});
test('server rejects past and current service slot and keeps tomorrow same clock',()=>{
 assert.match(customerScheduleError(booking('2026-12-05','21:00'),null,now),/時段已過/);
 assert.match(customerScheduleError(booking('2026-12-04','23:00'),null,now),/時段已過/);
 assert.equal(customerScheduleError(booking('2026-12-06','21:00'),null,now),null);
 assert.equal(customerScheduleError(booking('2026-12-05','21:01 - 22:00'),null,now),null);
});
test('multiday medication checks each pair without dropping future days or changing input',()=>{
 const future=medication([{date:'2026-12-06',times:['09:00','11:00']}]);
 const before=JSON.stringify(future);assert.equal(customerScheduleError({},future,now),null);assert.equal(JSON.stringify(future),before);
 assert.match(customerScheduleError({},medication([{date:'2026-12-05',times:['09:00']},{date:'2026-12-06',times:['09:00']}]),now),/用藥/);
 assert.equal(customerScheduleError({},medication([{date:'2026-12-05',times:['21:30']}]),now),null);
});
test('server rechecks delayed submission and midnight with Taiwan timezone',()=>{
 assert.equal(customerScheduleError(booking('2026-12-05','21:00'),null,now-1),null);
 assert.match(customerScheduleError(booking('2026-12-05','21:00'),null,now+1),/已過/);
 const midnight=Date.parse('2026-12-06T00:00:00+08:00');
 assert.match(customerScheduleError(booking('2026-12-05','23:00'),null,midnight),/已過/);
 assert.equal(customerScheduleError(booking('2026-12-06','01:00'),null,midnight),null);
});
test('already normalized medicine tasks are checked too',()=>{
 assert.match(customerScheduleError({},{tasks:[{scheduledAt:'2026-12-05T12:00:00Z'}]},now),/用藥/);
});
