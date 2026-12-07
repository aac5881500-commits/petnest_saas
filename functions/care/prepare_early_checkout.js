/* eslint-disable require-jsdoc, max-len */
const {serviceTasks} = require("./service_tasks");
// Preserve all existing outcomes, including partly recorded medication tasks.
function prepareEarlyCheckout(booking, now, uid, byName) {
  const at = new Date(now).toISOString();
  const note = "提早退房，後續未執行";
  const meta = {actualAt: at, recordedAt: at, by: uid, byName, note, earlyCheckout: true};
  const medicationIds = []; const serviceIds = [];
  const m = booking.medication;
  const patch = {};
  if (m && !m.finalized && m.state === "confirmed") {
    const tasks = (m.tasks || []).map((task) => {
      if (Date.parse(task.scheduledAt) <= now || !Number.isFinite(Date.parse(task.scheduledAt)) ||
          task.finished || !["pending", "requested"].includes(task.result) ||
          Object.values(task.medicineResults || {}).some((v) => v !== "pending")) return task;
      medicationIds.push(task.id);
      return {...task, ...meta, result: "skipped", finished: true,
        medicineResults: Object.fromEntries((task.medicineIds || []).map((id) => [id, "skipped"]))};
    });
    if (medicationIds.length) patch.medication = {...m, tasks, revision: Number(m.revision || 0) + 1,
      history: [...(m.history || []), {action: "earlyCheckout", at, by: uid, byName, taskIds: medicationIds, note}]};
  }
  const records = {...(booking.careServiceRecords || {})};
  for (const task of serviceTasks(booking)) {
    if (task.record || !task.petId || Date.parse(task.scheduledAt) <= now) continue;
    serviceIds.push(task.id);
    records[task.id] = {...meta, revision: 1, scheduledAt: task.scheduledAt,
      result: "skipped", title: task.title, petId: task.petId};
  }
  if (serviceIds.length) patch.careServiceRecords = records;
  return {patch, medicationIds, serviceIds, at};
}
module.exports = {prepareEarlyCheckout};
