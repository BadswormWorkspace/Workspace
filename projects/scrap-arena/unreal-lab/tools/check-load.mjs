// Says whether the machine was quiet, and which timed runs count (issue #398, window 5):
//   node tools/check-load.mjs --quiet <load.jsonl>        before a measure
//   node tools/check-load.mjs --runs <folder> ...         after each run, all of them so far
//   node tools/check-load.mjs --once <folder>             one run that has no limit to pass
// record-load.ps1 writes load.jsonl. Prints { passed, failures, ... }; exit code 0 only
// when it passed. The limits were written on 2027-01-01, before any run was judged by them,
// and docs/scrap-arena/unreal-trial-window-5-plan.md says why. Which runs count is
// decided without looking at their frames.
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { basename, join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { checkCrowd } from './check-crowd.mjs';
import { checkDemolition, checkTimes } from './check-demolition.mjs';
import { checkFirstScene } from './check-first-scene.mjs';

// Processor time in percent of one core, as Windows counts it.
const LIMITS = {
  program: 100, // one program that is not ours, on average
  // All of them together, in percent of the whole processor, on average: the owner's limit
  // of 2026-12-30 for the Godot gate (cube-structures-plan-1c.md, D9a).
  others: 30,
  burstShare: 0.05, // of the samples may be over it: as many as the frames that may be slow
  errorShare: 0.1, // of the samples may be over the whole processor, which the counter sometimes says
  io: 50e6, // bytes a second that they read and write, on average
  gpu: 15, // percent of the graphics card, before a run
  gap: 10, // seconds without a sample
  samples: 10,
};
const GOOD_RUNS = 3;
const MOST_RUNS = 6;
const SLOW_START = 1.5; // times the fastest start
// The owner's for the first demo (graphics-and-vfx-bible.md): what the run says of itself, not what it was told.
const FIRST_SCENE_SIZE = [1920, 1080];

const mean = (values) => values.reduce((sum, value) => sum + value, 0) / values.length;
const cores = (percent) => (percent / 100).toFixed(1);

/** What the programs that are not ours did, the busiest first. */
function programs(load) {
  const sums = new Map();
  for (const { others } of load) {
    for (const { name, cpu, io } of others) {
      const sum = sums.get(name) ?? { name, cpu: 0, io: 0 };
      sums.set(name, { name, cpu: sum.cpu + cpu, io: sum.io + io });
    }
  }
  return [...sums.values()].map(({ name, cpu, io }) => ({ name, cpu: cpu / load.length, io: io / load.length })).sort((a, b) => b.cpu - a.cpu);
}

/** What was wrong with the machine during a run, in words. */
export function checkRunLoad(load) {
  if (load.length < LIMITS.samples) return [`only ${load.length} samples of the load, ${LIMITS.samples} needed`];
  const failures = [];
  const share = (one) => one.others_cpu / one.threads;
  const all = load;
  load = all.filter((one) => share(one) <= 100);
  const errors = all.length - load.length;
  if (!(errors <= all.length * LIMITS.errorShare)) return [`${errors} samples of ${all.length} were errors of the counter`];
  const each = programs(load);
  const names = (list) => list.slice(0, 3).map(({ name }) => name).join(', ');
  for (const { name, cpu } of each) if (cpu > LIMITS.program) failures.push(`${name} used ${cores(cpu)} cores, ${cores(LIMITS.program)} at most`);
  const others = mean(load.map(share));
  if (others > LIMITS.others) failures.push(`the other programs used ${Math.round(others)}% of the processor, ${LIMITS.others}% at most: ${names(each)}`);
  const bursts = load.filter((one) => share(one) > LIMITS.others);
  if (bursts.length > load.length * LIMITS.burstShare) {
    failures.push(`the other programs used more than ${LIMITS.others}% of the processor in ${bursts.length} samples of ${load.length}: ${names(programs(bursts))}`);
  }
  const io = mean(load.map((one) => one.others_io));
  if (io > LIMITS.io) failures.push(`the other programs read and wrote ${Math.round(io / 1e6)} MB a second, ${LIMITS.io / 1e6} at most: ${names([...each].sort((a, b) => b.io - a.io))}`);
  const gap = Math.max(...all.slice(1).map((one, i) => one.t - all[i].t));
  if (!(gap <= LIMITS.gap)) failures.push(`nothing recorded for ${Math.round(gap)} s: the machine stood still`);
  return failures;
}

/** The same before a run, when the graphics card must be free too. */
export function checkQuiet(load) {
  const failures = checkRunLoad(load);
  if (load.length < LIMITS.samples) return failures;
  if (load.some((one) => typeof one.gpu !== 'number')) failures.push('the graphics card could not be read');
  else if (mean(load.map((one) => one.gpu)) > LIMITS.gpu) failures.push(`the graphics card was in use, ${Math.round(mean(load.map((one) => one.gpu)))}%, ${LIMITS.gpu}% at most`);
  return failures;
}

const isCrowd = (scene) => scene.scenario === 'crowd';
const isFirst = (scene) => scene?.scenario === 'first-scene';
/** Whether the frames were fast enough. Only the building has a moment when it falls. */
const tooSlow = (scene) => checkTimes(isCrowd(scene) || isFirst(scene) ? { ...scene, falling_frames: scene.frames } : scene);

/** The memory of the whole graphics card in MB, other programs' too: as the run begins, and the most seen. */
function cardMemory(load) {
  const seen = load.map((one) => one.gpu_mb).filter((mb) => typeof mb === 'number');
  return seen.length ? { before: seen[0], most: Math.max(...seen) } : null;
}

const figuresOf = ({ name, start_up, load, scene }) => ({
  name,
  start_up,
  frames: scene?.frames ?? null,
  falling_frames: scene?.falling_frames,
  most_loose: scene?.most_loose,
  ...(isFirst(scene) ? {
    frames_after_turret_off: scene.frames_after_turret_off,
    frames_after_turret_landed: scene.frames_after_turret_landed,
    worst: scene.worst,
    threads: scene.threads,
    resolution: scene.resolution,
    memory_mb: scene.memory_mb,
    peak_memory_mb: scene.peak_memory_mb,
    card_mb: cardMemory(load),
  } : {}),
});

/** Why a first scene was not drawn at the size it is judged at. */
function wrongSize(scene) {
  if (!Array.isArray(scene.resolution)) return ['it does not say at what size it was drawn'];
  return scene.resolution.join() === FIRST_SCENE_SIZE.join() ? [] : [`it was drawn at ${scene.resolution.join(' x ')}, not at ${FIRST_SCENE_SIZE.join(' x ')}`];
}

/** Which runs count, whether another is needed, and whether those that count are fast enough. */
export function judgeRuns(runs, checkFirst = checkFirstScene) {
  const starts = runs.map((run) => run.start_up).filter((seconds) => seconds > 0);
  const fastest = Math.min(...starts);
  const kept = [];
  const discarded = [];
  runs.forEach((run, i) => {
    const why = checkRunLoad(run.load);
    if (i === 0) why.unshift('the first run only warms up');
    if (!(run.start_up > 0)) why.push('it does not say how long it took to start');
    else if (run.start_up > fastest * SLOW_START) why.push(`it started in ${run.start_up} s, the fastest in ${fastest}`);
    if (run.pictures.length) why.push(`it saved pictures: ${run.pictures.join(', ')}`);
    if (run.scene?.finished !== true) why.push('it did not play to its end');
    if (isFirst(run.scene)) why.push(...wrongSize(run.scene));
    if (why.length) discarded.push({ ...figuresOf(run), why });
    else kept.push(run);
  });
  const all = (check) => kept.flatMap((run) => check(run.scene).map((why) => `${run.name}: ${why}`));
  const slow = all(tooSlow);
  // Criterion 7, how the building falls, is not about time: it is told, and changes nothing here.
  const failures = [...slow, ...all((scene) => (isCrowd(scene) ? checkCrowd(scene) : isFirst(scene) ? checkFirst(scene, scene.drive) : []))];
  if (kept.length < GOOD_RUNS) failures.unshift(`${kept.length} good runs of ${GOOD_RUNS}`);
  return {
    passed: failures.length === 0,
    failures,
    more: kept.length < GOOD_RUNS && runs.length < MOST_RUNS,
    holds: kept.length < GOOD_RUNS ? null : slow.length === 0,
    kept: kept.map((run) => run.name),
    figures: kept.map(figuresOf),
    discarded,
    building: all((scene) => (isCrowd(scene) || isFirst(scene) ? [] : checkDemolition(scene))),
  };
}

/** One run that only shows where it stops holding: nothing is asked of its frames. */
export function judgeOnce(run) {
  const failures = checkRunLoad(run.load);
  if (run.pictures.length) failures.push(`it saved pictures: ${run.pictures.join(', ')}`);
  failures.push(...(run.scene ? checkCrowd(run.scene) : ['it did not play to its end']));
  return { passed: failures.length === 0, failures, holds: run.scene ? tooSlow(run.scene).length === 0 : null, figures: figuresOf(run) };
}

/** One sample a line. The last may be cut short, when the recorder was stopped while writing. */
export function readLoad(text) {
  const whole = text.replace(/^\uFEFF/, '').split(/\r?\n/);
  const last = whole.pop();
  const load = whole.map((line, i) => {
    try { return JSON.parse(line); } catch { throw new Error(`the record of the load is broken at line ${i + 1}`); }
  });
  try { load.push(JSON.parse(last)); } catch { /* empty, or cut */ }
  return load;
}

export function readRun(folder) {
  const read = (name) => (existsSync(join(folder, name)) ? readFileSync(join(folder, name), 'utf8') : '');
  const text = read('demolition.json') || read('crowd.json') || read('first-scene.json');
  const scene = text ? JSON.parse(text) : null;
  return {
    name: basename(folder),
    load: readLoad(read('load.jsonl')),
    start_up: scene?.start_up_s ?? null,
    pictures: readdirSync(folder).filter((name) => /\.(png|jpe?g|bmp|exr)$/i.test(name)),
    scene,
  };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [what, ...paths] = process.argv.slice(2);
  let answer;
  try {
    if (!paths.length || !['--quiet', '--runs', '--once'].includes(what)) throw new Error('say --quiet <load.jsonl>, --runs <folder> ... or --once <folder>');
    if (what === '--runs') answer = judgeRuns(paths.map(readRun));
    else if (what === '--once') answer = judgeOnce(readRun(paths[0]));
    else {
      const load = readLoad(readFileSync(paths[0], 'utf8'));
      const failures = checkQuiet(load);
      answer = { passed: failures.length === 0, failures, busiest: programs(load).slice(0, 5) };
    }
  } catch (error) {
    answer = { passed: false, failures: [error.message], more: false };
  }
  console.log(JSON.stringify(answer));
  process.exitCode = answer.passed ? 0 : 1;
}
