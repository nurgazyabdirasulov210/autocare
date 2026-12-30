const { onDocumentWritten } = require('firebase-functions/v2/firestore');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');
const { createHash } = require('node:crypto');

const db = getFirestore();
async function notify(uids, type, title, body, jobId) {
  const tokens = new Set();
  for (const uid of new Set(uids.filter(Boolean))) {
    const [user, token] = await Promise.all([
      db.collection('users').doc(uid).get(), db.collection('pushTokens').doc(uid).get()
    ]);
    if (user.data()?.notifySettings?.[type] === false) continue;
    for (const t of token.data()?.fcmTokens || []) tokens.add(t);
  }
  const list = [...tokens];
  for (let i = 0; i < list.length; i += 500) {
    const batch = list.slice(i, i + 500);
    const result = await getMessaging().sendEachForMulticast({
      tokens: batch, notification: { title, body },
      data: jobId ? { route: 'job', id: jobId } : { route: 'garage' },
    });
    for (let n = 0; n < result.responses.length; n++) {
      const code = result.responses[n].error?.code;
      if (code) console.warn('FCM delivery failed', code);
    }
  }
}

exports.jobNotifications = onDocumentWritten('jobs/{id}', async (event) => {
  const before = event.data?.before.data(), after = event.data?.after.data();
  if (!after) return;
  const id = event.params.id;
  if (!before) {
    const admins = await db.collection('users').where('role', '==', 'admin').get();
    await notify([after.masterId, ...admins.docs.map(d => d.id)], 'status', 'Новая запись',
      after.car + ': ' + after.service, id);
    return;
  }
  const tasks = [];
  if (before.date !== after.date || before.masterId !== after.masterId) {
    tasks.push(notify([after.ownerId, after.masterId], 'status', 'Запись перенесена', after.car, id));
  }
  if (before.estimateVersion !== after.estimateVersion && after.status === 'waitingApproval') {
    tasks.push(notify([after.ownerId], 'status', 'Смета ждёт согласования', after.car, id));
  } else if (before.approved !== after.approved && after.approved != null) {
    tasks.push(notify([after.masterId], 'status', after.approved ? 'Смета согласована' : 'Смета отклонена', after.car, id));
  } else if (before.status !== after.status) {
    const labels = { confirmed: 'Запись подтверждена', inDiagnostics: 'Диагностика',
      inProgress: 'В ремонте', waitingParts: 'Ждём запчасти', ready: 'Машина готова',
      completed: 'Машина выдана', cancelled: 'Запись отменена' };
    tasks.push(notify([after.ownerId], 'status', labels[after.status] || 'Статус изменён', after.car, id));
  }
  const prev = new Set((before.messages || []).map(m => m.id));
  for (const message of after.messages || []) {
    if (prev.has(message.id) || message.isSystem) continue;
    const recipient = message.role === 'client' ? after.masterId : after.ownerId;
    tasks.push(notify([recipient], 'chat', message.senderName || 'Сообщение', message.text || 'Фото', id));
  }
  if (!before.rating && after.rating > 0) {
    const admins = await db.collection('users').where('role', '==', 'admin').get();
    tasks.push(notify([after.masterId, ...admins.docs.map(d => d.id)], 'status', 'Новый отзыв', '★'.repeat(after.rating), id));
  }
  await Promise.all(tasks);
});

async function once(key, action) {
  const id = createHash('sha256').update(key).digest('hex');
  const ref = db.collection('notificationMarkers').doc(id);
  try {
    await ref.create({ at: new Date() });
  } catch (e) {
    if (e.code === 6 || e.code === 'already-exists') return;
    throw e;
  }
  try { await action(); } catch (e) { await ref.delete(); throw e; }
}

exports.bookingReminders = onSchedule('every 15 minutes', async () => {
  const now = Date.now();
  const from = new Date(now).toISOString();
  const to = new Date(now + 2 * 3600000).toISOString();
  const jobs = await db.collection('jobs').where('date', '>=', from).where('date', '<=', to).get();
  for (const doc of jobs.docs) {
    const j = doc.data();
    if (!['booked', 'confirmed'].includes(j.status)) continue;
    await once('booking:' + doc.id + ':' + j.date, () =>
      notify([j.ownerId], 'status', 'Скоро запись в AutoCare', j.car, doc.id));
  }
});

exports.serviceReminders = onSchedule({ schedule: 'every day 09:00', timeZone: 'Asia/Bishkek' }, async () => {
  const cars = await db.collection('cars').get();
  for (const doc of cars.docs) {
    const c = doc.data(), due = c.nextServiceDate?.toMillis?.();
    const byDate = due != null && due <= Date.now() + 86400000;
    const byKm = c.nextServiceKm != null && c.mileage >= c.nextServiceKm - 800;
    if (!byDate && !byKm) continue;
    await once('service:' + doc.id + ':' + (due || '') + ':' + (c.nextServiceKm || ''), () =>
      notify([c.ownerId], 'service', 'Пора на ТО', (c.brand || '') + ' ' + (c.model || ''), null));
  }
});
