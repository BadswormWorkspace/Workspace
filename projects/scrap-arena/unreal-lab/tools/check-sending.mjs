// Whether anything was sent to Epic since a run began: reads the logs that the program for crash
// reports leaves on the PC. The project switches both kinds of sending off, in
// project/Config/DefaultEditorSettings.ini; this looks at what really happened.
//
//   node tools/check-sending.mjs <folder of the logs> <when the run began, as an ISO time> [the run's own logs]
//
// The run's own logs say whether that program started. If it did and left no log here, this fails:
// it would have looked at nothing.

import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

const SIGNS = [
  [/StartSession/, 'a session with the usage statistics was opened'],
  [/pending files to upload|All uploads done/, 'a crash report was sent, or was about to be'],
];

export function checkSending(folder, since, runLogs = []) {
  if (Number.isNaN(since.getTime())) throw new Error('the start is not a time');
  const names = existsSync(folder) ? readdirSync(folder).filter((name) => name.endsWith('.log')) : [];
  const ours = names.filter((name) => statSync(join(folder, name)).mtime >= since);
  const failures = ours.flatMap((name) => {
    const text = readFileSync(join(folder, name), 'utf8');
    return SIGNS.filter(([sign]) => sign.test(text)).map(([, what]) => `${name}: ${what}`);
  });
  const started = runLogs.some((file) => existsSync(file) && /Started CrashReportClient/.test(readFileSync(file, 'utf8')));
  if (started && ours.length === 0) failures.push('the program that sends started, and its log was not found');
  return { passed: failures.length === 0, failures, logs: ours.length };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const answer = checkSending(process.argv[2], new Date(process.argv[3]), process.argv.slice(4));
  console.log(JSON.stringify(answer));
  process.exitCode = answer.passed ? 0 : 1;
}
