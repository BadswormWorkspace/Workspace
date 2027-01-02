import assert from 'node:assert/strict';
import { test } from 'node:test';
import { checkFirstScene } from '../check-first-scene.mjs';

const whole = { step: 'cut', why: 'nothing', tank_cubes: 900, loose: 0, from_start_m: 0.01 };
const won = ['shot_fired', 'shell_landed', 'cubes_broken', 'turret_off', 'turret_collected', 'restarted'];
const lost = ['shot_fired', 'shell_landed', 'cubes_broken', 'tank_core_gone', 'turret_off', 'restarted'];
const right = () => ({
  scenario: 'first-scene', drive: 'forces', finished: true, failed: '',
  sun: [-42, 35],
  start: { ...whole },
  seat: { in: true, out: true, moved_m: 0.01, back_moved_m: 0.02, over_top_m: 1, aside_m: 1 },
  too_near: { reach: 'low', shots: 0 },
  cut: { step: 'collect', why: 'nothing', shells: 6 },
  collected: { step: 'done', away_m: 2.4, enter_at_once: false },
  done: { after_s: 3.0, enter: true },
  again_1: { ...whole },
  core: { step: 'failed', why: 'core_first', shells: 9 },
  failed_enter: true,
  again_2: { ...whole },
  events: [...lost, ...won].map((name, at) => [name, at]),
});
const wrong = (change) => { const run = right(); change(run); return checkFirstScene(run, 'forces'); };

test('a run that plays the scene to its two ends passes', () => assert.deepEqual(checkFirstScene(right(), 'forces'), []));

test('each thing that is not so is said', () => {
  for (const [change, said] of [
    [(run) => { run.scenario = 'round'; }, /not the first scene/],
    [(run) => { run.drive = 'formula'; }, /drove by/],
    [(run) => { run.start.step = 'collect'; }, /start/],
    [(run) => { run.sun = [-88, 58]; }, /sun/],
    [(run) => { delete run.sun; }, /sun/],
    [(run) => { delete run.seat; }, /seat/],
    [(run) => { run.seat.in = false; }, /seat/],
    [(run) => { run.seat.out = false; }, /seat/],
    [(run) => { run.seat.moved_m = 0.11; }, /0.11 m/],
    [(run) => { run.seat.back_moved_m = 0.5; }, /0.5 m/],
    [(run) => { run.seat.over_top_m = 0.4; }, /0.4 m/],
    [(run) => { run.seat.aside_m = -1; }, /-1 m/],
    [(run) => { run.too_near.reach = 'ok'; }, /out of reach/],
    [(run) => { run.too_near.shots = 1; }, /out of reach/],
    [(run) => { run.cut.step = 'failed'; }, /ring/],
    [(run) => { run.cut.shells = 0; }, /ring/],
    [(run) => { run.collected.step = 'collect'; }, /collected/],
    [(run) => { run.collected.away_m = 2.6; }, /2.6 m/],
    [(run) => { run.collected.enter_at_once = true; }, /Enter/],
    [(run) => { run.done.after_s = 2.5; }, /2.5 s/],
    [(run) => { run.done.after_s = 3.5; }, /3.5 s/],
    [(run) => { run.done.enter = false; }, /Enter/],
    [(run) => { run.again_1.tank_cubes = 899; }, /again_1: .*899/],
    [(run) => { run.again_1.loose = 2; }, /again_1: .*loose/],
    [(run) => { run.again_2.from_start_m = 3; }, /again_2: .*3 m/],
    [(run) => { run.again_2.why = 'core_first'; }, /again_2/],
    [(run) => { run.core.why = 'turret_broke'; }, /core/],
    [(run) => { run.failed_enter = false; }, /Enter/],
    [(run) => { run.events = run.events.filter(([name]) => name !== 'turret_collected'); }, /events/],
    [(run) => { [run.events[3], run.events[4]] = [run.events[4], run.events[3]]; }, /events/],
    [(run) => { delete run.cut; }, /ring/],
    [(run) => { delete run.again_2; }, /again_2/],
  ]) {
    assert.match(wrong(change).join('\n'), said);
  }
});

test('a run that stopped says where, and nothing else', () => {
  assert.deepEqual(wrong((run) => { run.finished = false; run.failed = 'collect'; }), ['it stopped at collect']);
});
