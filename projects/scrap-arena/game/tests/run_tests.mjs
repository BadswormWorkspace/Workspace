// Runs the Scrap Arena headless tests and fails each file that exits with an error or whose
// output has a script error: Godot reports one and goes on, so a test can print PASS after it.
//
//   node projects/scrap-arena/game/tests/run_tests.mjs                 every test
//   node projects/scrap-arena/game/tests/run_tests.mjs test_stage3     the files named
//
// GODOT names the Godot executable (on Windows, the console one); without it, godot is run.
// JOBS is how many files run at once, 4 without it. In a new checkout, import the project
// first: godot --headless --path projects/scrap-arena/game --import
//
// Each file runs with --fixed-fps 60: one physics tick a frame, however busy the PC is. In real
// time two ticks can fall in one frame, and a test that counts ticks then looks too early for
// what the game does once a frame (#244). Those in REAL_TIME measure real time: they run without
// it, after the others and one at a time.
import { spawn } from 'node:child_process';
import { mkdtempSync, readdirSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const GODOT = process.env.GODOT || 'godot';
const JOBS = Number(process.env.JOBS) || 4;
const TIMEOUT_MINUTES = 10;
const REAL_TIME = ['test_scale_bench.gd'];
const tests = path.dirname(fileURLToPath(import.meta.url));
const game = path.dirname(tests);

const named = process.argv.slice(2).map(name => path.basename(name, '.gd') + '.gd');
const all = readdirSync(tests).filter(file => /^test_.*\.gd$/.test(file) || file === 'check_physics_engine.gd').sort();
const missing = named.filter(file => !readdirSync(tests).includes(file));
if (missing.length) {
  console.error(`No such test: ${missing.join(', ')}`);
  process.exit(2);
}
const chosen = named.length ? named : all;
const total = chosen.length;
const queue = chosen.filter(file => !REAL_TIME.includes(file));
const logs = mkdtempSync(path.join(tmpdir(), 'scrap-arena-tests-'));

function run(file) {
  return new Promise((resolve, reject) => {
    const rate = REAL_TIME.includes(file) ? [] : ['--fixed-fps', '60'];
    const godot = spawn(GODOT, ['--headless', ...rate, '--path', game, '-s', `res://tests/${file}`], { stdio: ['ignore', 'pipe', 'pipe'] });
    const chunks = [];
    let late = false;
    godot.stdout.on('data', chunk => chunks.push(chunk));
    godot.stderr.on('data', chunk => chunks.push(chunk));
    const timer = setTimeout(() => { late = true; godot.kill(); }, TIMEOUT_MINUTES * 60 * 1000);
    godot.on('error', reject);
    godot.on('close', code => {
      clearTimeout(timer);
      const output = Buffer.concat(chunks).toString('utf8').replace(/\x1b\[[0-9;]*m/g, '');
      writeFileSync(path.join(logs, file.replace(/\.gd$/, '.log')), output);
      const reasons = [];
      if (late) reasons.push(`still running after ${TIMEOUT_MINUTES} minutes`);
      else if (code !== 0) reasons.push(`exit code ${code}`);
      if (output.includes('SCRIPT ERROR')) reasons.push('script error');
      resolve({ file, reasons, lines: output.split(/\r?\n/).filter(line => /^FAIL|SCRIPT ERROR/.test(line)) });
    });
  });
}

const failed = [];
async function work() {
  while (queue.length) {
    const { file, reasons, lines } = await run(queue.shift());
    if (!reasons.length) continue;
    failed.push(file);
    console.log(`FAIL ${file}: ${reasons.join(', ')}`);
    for (const line of [...new Set(lines)].slice(0, 10)) console.log(`     ${line}`);
  }
}
try {
  await Promise.all(Array.from({ length: Math.min(JOBS, total) }, work));
  queue.push(...chosen.filter(file => REAL_TIME.includes(file)));
  await work();
} catch (error) {
  console.error(error.code === 'ENOENT' ? `Godot not found: ${GODOT}. Set GODOT to its executable.` : error.message);
  process.exit(2);
}
console.log(`${total - failed.length} of ${total} test files passed. Logs: ${logs}`);
process.exit(failed.length ? 1 : 0);
