const test = require('node:test');
const assert = require('node:assert/strict');
const { localParts, minutes, fitsSchedule, overlaps } = require('./booking');
const schedule = { mon: { from: '09:00', to: '18:00', breakFrom: '13:00', breakTo: '14:00' } };
const at = (time) => Date.parse('2026-12-28T' + time + ':00+06:00');

test('uses Kyrgyzstan calendar day', () => {
  assert.equal(localParts(at('00:15')).day, '2026-12-28');
  assert.equal(localParts(at('00:15')).weekday, 'mon');
});
test('validates time strings', () => {
  assert.equal(minutes('09:30'), 570);
  assert.ok(Number.isNaN(minutes('25:00')));
  assert.ok(Number.isNaN(minutes(undefined)));
});
test('respects work hours and break', () => {
  assert.equal(fitsSchedule(at('11:30'), 90, schedule), true);
  assert.equal(fitsSchedule(at('12:00'), 90, schedule), false);
  assert.equal(fitsSchedule(at('14:00'), 240, schedule), true);
  assert.equal(fitsSchedule(at('17:30'), 60, schedule), false);
  assert.equal(fitsSchedule(at('09:00'), 0, schedule), false);
  assert.equal(fitsSchedule(at('09:00') + 86400000, 60, schedule), false);
});
test('adjacent bookings do not overlap', () => {
  assert.equal(overlaps({ from: 1, to: 3 }, { from: 3, to: 5 }), false);
  assert.equal(overlaps({ from: 1, to: 4 }, { from: 3, to: 5 }), true);
});
