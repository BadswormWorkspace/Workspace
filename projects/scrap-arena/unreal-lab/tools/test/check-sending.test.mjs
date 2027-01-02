import assert from 'node:assert/strict';
import { mkdtempSync, rmSync, utimesSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { checkSending } from '../check-sending.mjs';

const START = new Date('2027-01-01T22:00:00Z');
const BEFORE = new Date('2027-01-01T21:59:00Z');
const AFTER = new Date('2027-01-01T22:01:00Z');

function folderWith(t, logs) {
  const folder = mkdtempSync(join(tmpdir(), 'sending-'));
  t.after(() => rmSync(folder, { recursive: true }));
  for (const [name, text, at] of logs) {
    writeFileSync(join(folder, name), text);
    utimesSync(join(folder, name), at, at);
  }
  return folder;
}

test('a session with the usage statistics fails', (t) => {
  const folder = folderWith(t, [['a.log', 'x\nLogAnalytics: Display: [CrashReporter.Release] AnalyticsET::StartSession ( APIServer = y )\n', AFTER]]);
  const answer = checkSending(folder, START);
  assert.equal(answer.passed, false);
  assert.deepEqual(answer.failures, ['a.log: a session with the usage statistics was opened']);
});

test('a crash report that is being sent, or was, fails', (t) => {
  for (const line of ["CoreLog: Got 6 pending files to upload from 'UECC'", 'CoreLog: All uploads done']) {
    const answer = checkSending(folderWith(t, [['a.log', line, AFTER]]), START);
    assert.deepEqual(answer.failures, ['a.log: a crash report was sent, or was about to be']);
  }
});

test('what was written before the start is not of this run', (t) => {
  const answer = checkSending(folderWith(t, [['old.log', 'AnalyticsET::StartSession\nAll uploads done', BEFORE]]), START);
  assert.deepEqual(answer, { passed: true, failures: [], logs: 0 });
});

test('the program may start, as long as it sends nothing', (t) => {
  const answer = checkSending(folderWith(t, [['a.log', 'LogInit: ExecutableName: CrashReportClientEditor.exe', AFTER]]), START);
  assert.deepEqual(answer, { passed: true, failures: [], logs: 1 });
});

test('a program that started and left no log is a failure: nothing was looked at', (t) => {
  const run = folderWith(t, [['game.log', 'LogWindows: Started CrashReportClient (pid=1)\n', AFTER]]);
  const why = ['the program that sends started, and its log was not found'];
  assert.deepEqual(checkSending(join(tmpdir(), 'no-such-folder-of-logs'), START, [join(run, 'game.log')]), { passed: false, failures: why, logs: 0 });
  const old = folderWith(t, [['old.log', 'LogInit: nothing', BEFORE]]);
  assert.deepEqual(checkSending(old, START, [join(run, 'game.log')]).failures, why);
  const ours = folderWith(t, [['a.log', 'LogInit: nothing', AFTER]]);
  assert.equal(checkSending(ours, START, [join(run, 'game.log'), join(run, 'not-there.txt')]).passed, true);
});

test('no folder passes only when the program did not start', () => {
  assert.deepEqual(checkSending(join(tmpdir(), 'no-such-folder-of-logs'), START), { passed: true, failures: [], logs: 0 });
});

test('a start that is no time is an error, not a pass', () => {
  assert.throws(() => checkSending(tmpdir(), new Date('nonsense')), /not a time/);
});
