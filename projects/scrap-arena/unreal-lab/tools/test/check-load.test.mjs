import assert from 'node:assert/strict';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { checkQuiet, checkRunLoad, judgeOnce, judgeRuns, readLoad, readRun } from '../check-load.mjs';

const MB = 1e6;
const sample = (t, others = [], more = {}) => ({ t, at: '21:00:00', threads: 20, ours: { cpu: 300, io: 90 * MB }, others, others_cpu: others.reduce((sum, each) => sum + each.cpu, 0), others_io: others.reduce((sum, each) => sum + each.io, 0), gpu: 3, disk_busy: 2, ...more });
const load = (others = [{ name: 'explorer', cpu: 10, io: 0 }], more = {}) => Array.from({ length: 20 }, (_, i) => sample(i * 2, others, more));
const run = (name, more = {}) => ({ name, load: load(), start_up: 10, pictures: [], scene: { scenario: 'demolition', finished: true, start_up_s: 10, frames: { count: 2000, within_percent: 99, worst_ms: 30 }, falling_frames: { count: 700 } }, ...more });
const four = () => ['timed-1', 'timed-2', 'timed-3', 'timed-4'].map((name) => run(name));

test('a machine at rest is quiet', () => assert.deepEqual(checkQuiet(load()), []));

test('a program at work is named, with what it does', () => {
  assert.match(checkQuiet(load([{ name: 'blender', cpu: 150, io: 0 }])).join('; '), /blender used 1\.5 cores/);
  assert.match(checkQuiet(load([{ name: 'backup', cpu: 5, io: 80 * MB }])).join('; '), /80 MB a second.*backup/);
  const many = ['a', 'b', 'c', 'd', 'e', 'f', 'g'].map((name) => ({ name, cpu: 90, io: 0 }));
  assert.match(checkQuiet(load(many)).join('; '), /the other programs used 32% of the processor, 30% at most/);
  assert.deepEqual(checkQuiet(load(many, { threads: 32 })), []);
});

test('the graphics card counts before a run, not during it', () => {
  const busy = load(undefined, { gpu: 90 });
  assert.match(checkQuiet(busy).join('; '), /graphics card/);
  assert.deepEqual(checkRunLoad(busy), []);
});

test('a card that could not be read is not taken for a quiet one', () => assert.match(checkQuiet(load(undefined, { gpu: null })).join('; '), /graphics card/));

test('too little of a record proves nothing', () => {
  assert.match(checkQuiet([]).join('; '), /0 samples/);
  assert.match(checkRunLoad(load().slice(0, 4)).join('; '), /4 samples/);
});

test('a hole in the record is a machine that stood still', () => {
  const held = load().map((each, i) => (i < 10 ? each : { ...each, t: each.t + 20 }));
  assert.match(checkRunLoad(held).join('; '), /nothing recorded for 22 s/);
});

test('a burst counts, even when the average is low', () => {
  const burst = load().map((each, i) => (i >= 8 && i < 10 ? sample(each.t, [{ name: 'git', cpu: 950, io: 0 }]) : each));
  assert.match(checkRunLoad(burst).join('; '), /more than 30% of the processor in 2 samples of 20: git/);
});

test('three good runs after the first one are enough', () => {
  const answer = judgeRuns(four());
  assert.equal(answer.passed, true);
  assert.deepEqual(answer.kept, ['timed-2', 'timed-3', 'timed-4']);
  assert.equal(answer.more, false);
  assert.match(answer.discarded[0].why.join(), /first run/);
});

test('a run that starts slowly is thrown away and played again', () => {
  const runs = four();
  runs[2].start_up = 35;
  const answer = judgeRuns(runs);
  assert.deepEqual(answer.kept, ['timed-2', 'timed-4']);
  assert.equal(answer.passed, false);
  assert.equal(answer.more, true);
  assert.match(answer.discarded[1].why.join(), /started in 35 s, the fastest in 10/);
  assert.equal(judgeRuns([...runs, run('timed-5')]).passed, true);
});

test('a start that nobody wrote down is not a good one', () => {
  const runs = four().map((each) => ({ ...each, start_up: null }));
  assert.deepEqual(judgeRuns(runs).kept, []);
});

test('it does not go on for ever', () => {
  const answer = judgeRuns(Array.from({ length: 6 }, (_, i) => run(`timed-${i + 1}`, { load: load([{ name: 'blender', cpu: 900, io: 0 }]) })));
  assert.equal(answer.more, false);
  assert.equal(answer.passed, false);
  assert.match(answer.failures.join('; '), /0 good runs of 3/);
});

test('bad frames never throw a run away, and a run thrown away keeps its frames in the answer', () => {
  const runs = four();
  runs[1].scene.frames = { count: 2000, within_percent: 40, worst_ms: 900 };
  const answer = judgeRuns(runs);
  assert.deepEqual(answer.kept, ['timed-2', 'timed-3', 'timed-4']);
  assert.equal(answer.passed, false);
  assert.match(answer.failures.join('; '), /timed-2: 40%/);
  runs[1].load = load([{ name: 'blender', cpu: 900, io: 0 }]);
  const thrown = judgeRuns(runs).discarded.find((each) => each.name === 'timed-2');
  assert.equal(thrown.frames.within_percent, 40);
});

test('a run that saved pictures, or did not end, does not count', () => {
  const runs = four();
  runs[1].pictures = ['seen-whole.png'];
  runs[2].scene = { ...runs[2].scene, finished: false };
  assert.deepEqual(judgeRuns(runs).kept, ['timed-4']);
  runs[3].scene = null;
  assert.deepEqual(judgeRuns(runs).kept, []);
});

test('reads a folder, also when the last line of the record was cut', () => {
  const folder = mkdtempSync(join(tmpdir(), 'load-'));
  try {
    writeFileSync(join(folder, 'load.jsonl'), `${JSON.stringify(sample(0))}\n${JSON.stringify(sample(2))}\n{"t":4,"oth`);
    writeFileSync(join(folder, 'demolition.json'), JSON.stringify(run('x').scene));
    const read = readRun(folder);
    assert.equal(read.load.length, 2);
    assert.equal(read.start_up, 10);
    assert.equal(read.scene.finished, true);
    assert.deepEqual(read.pictures, []);
  } finally { rmSync(folder, { recursive: true }); }
  assert.throws(() => readLoad('{"t":0}\n{"t":\n{"t":4}\n'), /line 2/);
});

test('a sample over the whole processor is an error of the counter, not a busy machine', () => {
  const wrong = load().map((each, i) => (i === 7 ? sample(each.t, [{ name: 'git', cpu: 2990, io: 0 }]) : each));
  assert.deepEqual(checkRunLoad(wrong), []);
  const often = load().map((each, i) => (i % 2 ? sample(each.t, [{ name: 'git', cpu: 2990, io: 0 }]) : each));
  assert.match(checkRunLoad(often).join('; '), /10 samples of 20 were errors/);
});

const place = { driven_m: 200, hits: 5, lost: 0, seen_percent: 100, farthest_m: 70, lowest_m: 0, highest_m: 0.3 };
const crowd = (more = {}) => ({ scenario: 'crowd', count: 16, finished: true, start_up_s: 10, most_loose: 40, vehicles: Array.from({ length: more.count ?? 16 }, () => ({ ...place })), frames: { count: 3600, within_percent: 97, worst_ms: 30 }, ...more });
const crowds = () => four().map((each) => ({ ...each, scene: crowd() }));

test('many vehicles are timed like the building, and the scene must be right too', () => {
  assert.equal(judgeRuns(crowds()).passed, true);
  const slow = crowds();
  slow[1].scene.frames = { count: 3600, within_percent: 80, worst_ms: 60 };
  assert.match(judgeRuns(slow).failures.join('; '), /timed-2: 80%/);
  const still = crowds();
  still[1].scene.vehicles[3].driven_m = 2;
  assert.match(judgeRuns(still).failures.join('; '), /timed-2: vehicle 4 drove 2 m/);
});

test('whether the frames hold is told apart from the scene, to know if fewer vehicles are worth a try', () => {
  const still = crowds();
  still[1].scene.vehicles[3].driven_m = 2;
  assert.equal(judgeRuns(still).holds, true);
  const slow = crowds();
  slow[1].scene.frames = { count: 3600, within_percent: 80, worst_ms: 60 };
  assert.equal(judgeRuns(slow).holds, false);
  assert.equal(judgeRuns(slow.slice(0, 2)).holds, null);
});

test('a run without a limit still says whether the machine was quiet', () => {
  const one = { ...run('crowd-32'), scene: crowd({ count: 32, frames: { count: 3600, within_percent: 50, worst_ms: 60 } }) };
  const answer = judgeOnce(one);
  assert.equal(answer.passed, true);
  assert.equal(answer.figures.frames.within_percent, 50);
  const busy = judgeOnce({ ...one, load: load([{ name: 'blender', cpu: 900, io: 0 }]) });
  assert.equal(busy.passed, false);
  assert.match(busy.failures.join('; '), /blender/);
  assert.equal(busy.figures.frames.within_percent, 50);
});

// A play of the first scene that check-first-scene.mjs accepts is long: here only what is timed.
const first = (more = {}) => ({ scenario: 'first-scene', drive: 'forces', finished: true, start_up_s: 10, resolution: [1920, 1080], memory_mb: 3500, peak_memory_mb: 3700, frames: { count: 2900, within_percent: 99, worst_ms: 25 }, frames_after_turret_off: { count: 110, median_ms: 9, p95_ms: 14, worst_ms: 25 }, frames_after_turret_landed: { count: 110, median_ms: 9, p95_ms: 13, worst_ms: 20 }, threads: { game: { median_ms: 4 }, render: { median_ms: 5 }, gpu: { median_ms: 7 } }, ...more });
const firsts = () => four().map((each) => ({ ...each, load: load(undefined, { gpu_mb: 4000 }), scene: first() }));
const fine = () => [];

test('the first scene is timed like the others, and has no building to fall', () => {
  const answer = judgeRuns(firsts(), fine);
  assert.equal(answer.passed, true, answer.failures.join('; '));
  assert.deepEqual(answer.building, []);
  const slow = firsts();
  slow[1].scene.frames = { count: 2900, within_percent: 80, worst_ms: 60 };
  assert.match(judgeRuns(slow, fine).failures.join('; '), /timed-2: 80%/);
});

test('the first scene must also have been played as it should', () => {
  assert.match(judgeRuns(firsts(), () => ['the turret was not collected']).failures.join('; '), /timed-2: the turret was not collected/);
  assert.equal(judgeRuns(firsts()).passed, false);
});

test('at another size the first scene does not count', () => {
  const runs = firsts();
  runs[2].scene.resolution = [1600, 900];
  const answer = judgeRuns(runs, fine);
  assert.deepEqual(answer.kept, ['timed-2', 'timed-4']);
  assert.match(answer.discarded[1].why.join(), /drawn at 1600 x 900, not at 1920 x 1080/);
  delete runs[2].scene.resolution;
  assert.match(judgeRuns(runs, fine).discarded[1].why.join(), /does not say at what size/);
});

test('each run tells its memory, the card, the separate times and the worst moments', () => {
  const runs = firsts();
  runs[1].load[0].gpu_mb = 1500;
  runs[1].load[9].gpu_mb = 5200;
  const [figures] = judgeRuns(runs, fine).figures;
  assert.deepEqual(figures.card_mb, { before: 1500, most: 5200 });
  assert.equal(figures.peak_memory_mb, 3700);
  assert.equal(figures.threads.gpu.median_ms, 7);
  assert.equal(figures.frames_after_turret_off.worst_ms, 25);
  runs[1].load = load();
  assert.equal(judgeRuns(runs, fine).figures[0].card_mb, null);
});

test('reads the folder of a first scene', () => {
  const folder = mkdtempSync(join(tmpdir(), 'load-'));
  try {
    writeFileSync(join(folder, 'load.jsonl'), `${JSON.stringify(sample(0))}\n`);
    writeFileSync(join(folder, 'first-scene.json'), JSON.stringify(first()));
    assert.equal(readRun(folder).scene.scenario, 'first-scene');
  } finally { rmSync(folder, { recursive: true }); }
});
