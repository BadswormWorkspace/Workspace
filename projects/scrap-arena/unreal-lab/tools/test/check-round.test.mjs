import assert from 'node:assert/strict';
import { test } from 'node:test';
import { checkRound } from '../check-round.mjs';

const good = {
  scenario: 'round', drive: 'forces', failed: '', total_s: 80, deepest_m: 0, struck: 40, shots: 45,
  fell: ['turret', 'heavy_cannon'], rests_at_m: 0.25, cannons: 1, scrap: 34,
  before: { kg: 320, top_mps: 14 }, mounted: true, after: { kg: 432.5, top_mps: 11.65 }, guns: 1, cannons_left: 0,
  wreck: { parts: [], scrap: 60 }, finished: true,
};
const failing = (change, pattern) => assert.match(checkRound({ ...good, ...change }, 'forces').join('; '), pattern);

test('a round played to its end passes', () => assert.deepEqual(checkRound(good, 'forces'), []));

test('a round that stops says where', () => {
  failing({ finished: false, failed: 'collect' }, /stopped at collect/);
  failing({ scenario: 'whole' }, /round/);
  failing({ drive: 'formula' }, /formula/);
});

test('the turret falls in one piece and stays above the ground', () => {
  failing({ fell: ['heavy_cannon'] }, /fell/);
  failing({ rests_at_m: 2.6 }, /rests/);
  failing({ deepest_m: -0.4 }, /below the ground/);
});

test('what was collected is mounted, and the vehicle feels it', () => {
  failing({ cannons: 0 }, /cannon/);
  failing({ scrap: 32 }, /scrap/);
  failing({ mounted: false }, /not mounted/);
  failing({ after: { kg: 320, top_mps: 11.65 } }, /kg/);
  failing({ after: { kg: 432.5, top_mps: 14 } }, /m\/s/);
  failing({ guns: 0 }, /gun/);
  failing({ cannons_left: 1 }, /twice/);
});

test('a tank killed at its core leaves scrap and no part', () => {
  failing({ wreck: { parts: ['track'], scrap: 60 } }, /track/);
  failing({ wreck: { parts: [], scrap: 0 } }, /wreck/);
  failing({ wreck: { parts: [], scrap: 64 } }, /wreck/);
  failing({ wreck: undefined }, /wreck/);
});
