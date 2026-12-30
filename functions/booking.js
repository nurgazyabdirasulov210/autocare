const transitions = {
  booked: ['confirmed', 'cancelled'],
  confirmed: ['inDiagnostics', 'cancelled'],
  inDiagnostics: ['waitingApproval', 'inProgress', 'cancelled'],
  waitingApproval: ['inProgress', 'cancelled'],
  inProgress: ['waitingParts', 'ready', 'waitingApproval'],
  waitingParts: ['inProgress'],
  ready: ['completed'],
  completed: [],
  cancelled: [],
};

function localParts(ms) {
  // AutoCare operates in Kyrgyzstan (UTC+06:00).
  const d = new Date(ms + 6 * 60 * 60 * 1000);
  const day = d.toISOString().slice(0, 10);
  const weekday = ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'][d.getUTCDay()];
  return { day, weekday, minute: d.getUTCHours() * 60 + d.getUTCMinutes() };
}

function minutes(value) {
  if (typeof value !== 'string' || !/^([01]\d|2[0-3]):[0-5]\d$/.test(value)) return NaN;
  const [h, m] = value.split(':').map(Number);
  return h * 60 + m;
}

function fitsSchedule(start, duration, schedule) {
  const { weekday, minute } = localParts(start);
  const day = schedule?.[weekday];
  if (!day || !Number.isInteger(duration) || duration <= 0) return false;
  const from = minutes(day.from), to = minutes(day.to);
  if (!(minute >= from && minute + duration <= to)) return false;
  if (day.breakFrom || day.breakTo) {
    const bf = minutes(day.breakFrom), bt = minutes(day.breakTo);
    if (!(bf >= from && bt > bf && bt <= to)) return false;
    if (minute < bt && minute + duration > bf) return false;
  }
  return true;
}

function overlaps(a, b) {
  return a.from < b.to && a.to > b.from;
}

module.exports = { transitions, localParts, minutes, fitsSchedule, overlaps };
