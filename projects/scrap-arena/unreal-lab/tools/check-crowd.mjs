// Checks what the scene with many vehicles left in crowd.json (ScrapCrowd.h). How long its
// frames took is check-load.mjs's to say, which calls this. The limits are those of
// docs/scrap-arena/unreal-trial-window-5-plan.md, written before the first run.
const LIMITS = {
  driven: 30, // metres in the minute, all the vehicles of one place together
  lowest: -0.5, // metres: a cube's height into the ground
  highest: 3,
  // The owner asked for at least sixteen nearby. That nearby means in sight and within 80 m is
  // dante's reading, which the owner confirmed. More than sixteen do not fit in it.
  near: 16,
  farthest: 80, // metres from the camera
  seen: 95, // percent of the frames
};

/** What is wrong with the scene, in words. */
export function checkCrowd(run) {
  const failures = [];
  const expect = (ok, why) => { if (!ok) failures.push(why); };
  expect(run.scenario === 'crowd', `this is ${run.scenario}, not the crowd`);
  expect(run.finished === true, 'it did not play to its end');
  const vehicles = run.vehicles ?? [];
  expect(run.count > 0 && vehicles.length === run.count, `${vehicles.length} vehicles, not ${run.count}`);
  vehicles.forEach((one, i) => {
    const name = `vehicle ${i + 1}`;
    expect(one.driven_m >= LIMITS.driven, `${name} drove ${one.driven_m} m, ${LIMITS.driven} wanted`);
    expect(one.hits > 0, `${name} was never hit`);
    expect(one.lowest_m >= LIMITS.lowest, `${name} went into the ground: ${one.lowest_m} m`);
    expect(one.highest_m <= LIMITS.highest, `${name} went up to ${one.highest_m} m, ${LIMITS.highest} at most`);
    if (run.count > LIMITS.near) return;
    expect(one.seen_percent >= LIMITS.seen, `${name} was in sight for ${one.seen_percent}% of the time, ${LIMITS.seen} wanted`);
    expect(one.farthest_m <= LIMITS.farthest, `${name} was ${one.farthest_m} m from the camera, ${LIMITS.farthest} at most`);
  });
  return failures;
}
