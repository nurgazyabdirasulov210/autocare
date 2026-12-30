const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getAuth } = require('firebase-admin/auth');
const { isDeepStrictEqual } = require('node:util');
const { transitions, localParts, minutes, fitsSchedule, overlaps } = require('./booking');

initializeApp();
const db = getFirestore();
const fail = (code, message) => { throw new HttpsError(code, message); };
const requireUid = (request) => request.auth?.uid || fail('unauthenticated', 'Войдите в аккаунт');
const userRef = (uid) => db.collection('users').doc(uid);
async function requireAdmin(request) {
  const uid = requireUid(request);
  if ((await userRef(uid).get()).data()?.role !== 'admin') {
    fail('permission-denied', 'Требуются права администратора');
  }
  return uid;
}
const categories = ['maintenance', 'diagnostics', 'engine', 'suspension', 'brakes', 'electrics', 'body', 'tires'];
const weekdays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
function validateMaster(data) {
  if (typeof data.name !== 'string' || !data.name.trim() || !Array.isArray(data.specializations) ||
      !data.specializations.length || data.specializations.some(c => !categories.includes(c)) ||
      typeof data.isActive !== 'boolean' || !data.schedule || !weekdays.every(d => d in data.schedule)) {
    fail('invalid-argument', 'Проверьте имя, специализации и график');
  }
  for (const day of weekdays) {
    const s = data.schedule[day];
    if (s == null) continue;
    const a = minutes(s.from), b = minutes(s.to);
    const bf = minutes(s.breakFrom), bt = minutes(s.breakTo);
    if (!(a < b) || ((s.breakFrom || s.breakTo) && !(a <= bf && bf < bt && bt <= b))) {
      fail('invalid-argument', 'Некорректное время работы или перерыва');
    }
  }
  return { name: data.name.trim(), specializations: [...new Set(data.specializations)],
    schedule: data.schedule, isActive: data.isActive };
}

exports.saveMaster = onCall(async (request) => {
  await requireAdmin(request);
  const data = request.data || {};
  const fields = validateMaster(data);
  if (data.uid) {
    const ref = userRef(String(data.uid));
    const snap = await ref.get();
    if (snap.data()?.role !== 'master') fail('not-found', 'Мастер не найден');
    await ref.update(fields);
    return { uid: ref.id };
  }
  if (typeof data.email !== 'string' || typeof data.password !== 'string' || data.password.length < 8) {
    fail('invalid-argument', 'Укажите email и пароль от 8 символов');
  }
  let account;
  try {
    account = await getAuth().createUser({ email: data.email.trim(), password: data.password, displayName: fields.name });
  } catch (e) {
    fail('invalid-argument', 'Не удалось создать аккаунт: ' + (e.code || 'ошибка Auth'));
  }
  try {
    await userRef(account.uid).set({ ...fields, role: 'master',
      ratingAvg: 0, ratingCount: 0, createdAt: new Date() });
  } catch (e) {
    await getAuth().deleteUser(account.uid);
    throw e;
  }
  return { uid: account.uid };
});

Object.assign(exports, require('./notifications'));

const same = (a, b) => isDeepStrictEqual(a ?? null, b ?? null);
const changed = (a, b) => [...new Set([...Object.keys(a), ...Object.keys(b)])].filter(k => !same(a[k], b[k]));
const allowedKeys = (keys, allowed) => keys.every(k => allowed.includes(k));
function parseDate(value) {
  const ms = Date.parse(value);
  if (!Number.isFinite(ms)) fail('invalid-argument', 'Некорректная дата');
  return ms;
}
function slotRef(masterId, day) {
  return db.collection('slots').doc(masterId + '_' + day);
}
exports.saveJob = onCall(async (request) => {
  const uid = requireUid(request);
  const job = request.data;
  if (!job || typeof job.id !== 'string' || !/^[a-zA-Z0-9_-]{1,100}$/.test(job.id) ||
      typeof job.ownerId !== 'string' || typeof job.masterId !== 'string' ||
      Buffer.byteLength(JSON.stringify(job)) > 850000) fail('invalid-argument', 'Некорректный или слишком большой заказ');
  const ref = db.collection('jobs').doc(job.id);
  return db.runTransaction(async tx => {
    const [actorSnap, oldSnap] = await Promise.all([tx.get(userRef(uid)), tx.get(ref)]);
    const actor = actorSnap.data(), old = oldSnap.data();
    const role = actor?.role;
    if (!['client', 'master', 'admin'].includes(role)) fail('permission-denied', 'Нет доступа');
    const start = parseDate(job.date);
    const oldStart = old ? parseDate(old.date) : null;
    const moved = old && (oldStart !== start || old.masterId !== job.masterId);
    const cancelled = job.status === 'cancelled';
    if (old) {
      if (role === 'client' && old.ownerId !== uid || role === 'master' && old.masterId !== uid) {
        fail('permission-denied', 'Нет доступа к заказу');
      }
      const keys = changed(old, job);
      if (!moved && job.master !== old.master) fail('permission-denied', 'Нельзя менять имя мастера');
      const common = ['messages', 'unreadForClient', 'unreadForMaster'];
      const client = [...common, 'items', 'approved', 'approvedAt', 'estimateVersions', 'estimateVersion',
        'status', 'statusHistory', 'cancelReason', 'rating', 'reviewTags', 'reviewText', 'date', 'master', 'masterId'];
      const master = [...common, 'status', 'statusHistory', 'cancelReason', 'items', 'estimateVersion',
        'approved', 'photos', 'mileageAtService', 'paymentMethod', 'paidAt'];
      const admin = [...new Set([...client, ...master])];
      if (!allowedKeys(keys, role === 'client' ? client : role === 'master' ? master : admin)) {
        fail('permission-denied', 'Нельзя изменять данные заказа');
      }
      const previousMessages = old.messages || [];
      const nextMessages = job.messages || [];
      if (!Array.isArray(nextMessages) || nextMessages.length < previousMessages.length ||
          !same(previousMessages, nextMessages.slice(0, previousMessages.length)) ||
          nextMessages.slice(previousMessages.length).some(m => !m.isSystem && m.role !== role)) {
        fail('permission-denied', 'Нельзя изменять историю чата');
      }
      if (old.status !== job.status && !(transitions[old.status] || []).includes(job.status)) {
        // Estimate approval starts work, rejection cancels an estimate.
        fail('failed-precondition', 'Недопустимый переход статуса');
      }
      if (role === 'client') {
        if (keys.some(k => ['items','approved','approvedAt','estimateVersions','estimateVersion'].includes(k)) &&
            old.status !== 'waitingApproval') fail('failed-precondition', 'Смета ещё недоступна');
        if (keys.some(k => ['rating','reviewTags','reviewText'].includes(k)) &&
            (old.status !== 'completed' || !Number.isInteger(job.rating) || job.rating < 1 || job.rating > 5)) {
          fail('failed-precondition', 'Отзыв доступен после выдачи автомобиля');
        }
        if (old.status !== job.status && !(
          job.status === 'cancelled' && ['booked','confirmed','inDiagnostics','waitingApproval'].includes(old.status) ||
          old.status === 'waitingApproval' && job.status === 'inProgress')) fail('permission-denied', 'Недоступный статус');
        const stripDecision = (items) => (items || []).map(({ ok, ...rest }) => rest);
        if (!same(stripDecision(old.items), stripDecision(job.items))) fail('permission-denied', 'Нельзя менять смету');
      }
      if (role === 'master') {
        if (keys.some(k => ['items','estimateVersion','approved'].includes(k)) &&
            !['inDiagnostics','waitingApproval','inProgress'].includes(old.status)) {
          fail('failed-precondition', 'Редактирование сметы недоступно');
        }
        if (keys.includes('approved') && job.approved != null) {
          fail('permission-denied', 'Смету согласовывает клиент');
        }
      }
      if (moved && !['booked', 'confirmed'].includes(old.status)) fail('failed-precondition', 'Перенос недоступен');
    } else {
      if (role !== 'admin' && (role !== 'client' || job.ownerId !== uid)) {
        fail('permission-denied', 'Нет доступа к созданию записи');
      }
      if ((job.items || []).length || job.approved != null || (job.photos || []).some(p => !p.isProblem) ||
          (job.rating || 0) !== 0) fail('invalid-argument', 'Некорректная новая запись');
    }
    if (!old || moved) {
      if (start <= Date.now() || cancelled || (!old && job.status !== 'booked')) {
        fail('failed-precondition', 'Выберите будущий свободный слот');
      }
      const [masterSnap, carSnap] = await Promise.all([
        tx.get(userRef(job.masterId)), tx.get(db.collection('cars').doc(String(job.carId)))
      ]);
      const master = masterSnap.data();
      if (master?.role !== 'master' || master.isActive === false || carSnap.data()?.ownerId !== job.ownerId) {
        fail('failed-precondition', 'Мастер или автомобиль недоступен');
      }
      {
        const titles = String(job.service || '').split(', ');
        const serviceSnaps = await Promise.all(titles.map(t => tx.get(db.collection('services').doc(t))));
        const services = serviceSnaps.map(s => s.data());
        if (!services.length || services.some(s => !s || s.isHidden) ||
            (!old && services.reduce((n, s) => n + (s.durationMin || 0), 0) !== job.duration) ||
            services.some(s => !(master.specializations || []).includes(s.category) ||
              (s.masterIds?.length && !s.masterIds.includes(job.masterId)))) {
          fail('failed-precondition', 'Услуги или длительность изменились');
        }
      }
      if (!fitsSchedule(start, job.duration, master.schedule)) fail('failed-precondition', 'Вне графика мастера');
      job.master = master.name;
    }
    const newDay = localParts(start).day;
    const oldDay = old ? localParts(oldStart).day : newDay;
    const newSlot = slotRef(job.masterId, newDay);
    const oldSlot = old ? slotRef(old.masterId, oldDay) : newSlot;
    const changeSlot = !old || moved || (cancelled && old.status !== 'cancelled');
    if (changeSlot) {
      const newSnap = await tx.get(newSlot);
      const oldSlotSnap = oldSlot.path === newSlot.path ? newSnap : await tx.get(oldSlot);
      const clean = (s) => (s.data()?.busy || []).filter(b => b.jobId !== job.id);
      const busy = clean(newSnap);
      const interval = { from: start, to: start + job.duration * 60000, jobId: job.id };
      if (!cancelled && busy.some(b => overlaps(b, interval))) fail('already-exists', 'Слот уже занят');
      if (oldSlot.path !== newSlot.path) tx.set(oldSlot, { busy: clean(oldSlotSnap) }, { merge: true });
      tx.set(newSlot, { day: newDay, masterId: job.masterId, masterName: job.master,
        busy: cancelled ? busy : [...busy, interval] }, { merge: true });
    }
    tx.set(ref, job);
    return { id: job.id };
  });
});
