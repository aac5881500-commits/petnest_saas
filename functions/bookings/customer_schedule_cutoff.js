/* eslint-disable require-jsdoc, max-len */
const {serviceTasks}=require('../care/service_tasks');
function customerScheduleError(booking,medication,now=Date.now()) {
  const passed=(value)=>Number.isFinite(Date.parse(value)) && Date.parse(value)<=now;
  const service=serviceTasks(booking).find((task)=>passed(task.scheduledAt));
  if(service)return '已選的陪玩／服務時段已過，請返回重新選擇';
  const request=medication?.request;
  for(const p of request?.preferences || []) {
    let days=p.dates;
    if(!days && Array.isArray(p.times)) {
      const key=require('../medication/medication_logic').key;
      const first=key(booking.startDate),last=key(booking.endDate);
      days=[];
      for(let at=Date.parse(first+'T00:00:00+08:00'),end=Date.parse(last+'T00:00:00+08:00');at<end;at+=86400000) {
        days.push({date:new Date(at+8*3600000).toISOString().slice(0,10),times:p.times});
      }
    }
    for(const day of days || [])for(const time of day.times || []) {
      if(passed(day.date+'T'+time+':00+08:00'))return '用藥安排含已過的日期／時間，請返回調整';
    }
  }
  if((medication?.tasks || []).some((task)=>passed(task.scheduledAt)))return '用藥安排含已過的日期／時間，請返回調整';
  return null;
}
module.exports={customerScheduleError};
