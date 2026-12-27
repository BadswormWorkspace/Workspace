import { COUNTED_CLIS } from './ledger.mjs';

/**
 * The review turns the ledgers of the employees into the data the producer shows the owner: efficiency
 * compared within a role, what the unranked roles cost, the issues that cost most per point, the sizes
 * set, and notes on how far the figures can be trusted. It is pure and recommends nothing: the owner decides.
 */

/** A `memory.md` strictly larger than this is flagged. */
export const MEMORY_LIMIT_BYTES = 12 * 1024;
const WORST_ISSUES = 5;
const ESTIMATE_NOTE = 'Costs are estimates from list prices; on a subscription plan they are not what you pay.';

const compareText = (a, b) => (a < b ? -1 : a > b ? 1 : 0);
const byName = (a, b) => compareText(a.name, b.name);
const unique = values => [...new Set(values)].sort(compareText);

/** The median of `values`; the mean of the two middle ones for an even count, `null` for none. */
function median(values) {
  if (values.length === 0) return null;
  const sorted = [...values].sort((a, b) => a - b);
  const middle = sorted.length >> 1;
  return sorted.length % 2 === 1 ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2;
}

/**
 * The predecessor of `employee` as the review shows it, with `readable` false when the lock that should
 * hold its efficiency is missing or is no `lockRecord` snapshot. `predecessors` maps a name to its parsed `record.lock`.
 */
function predecessorOf(employee, predecessors) {
  const name = employee.predecessor ?? null;
  if (name === null) return { entry: null, readable: true };
  const lock = Object.hasOwn(predecessors, name) ? predecessors[name] : undefined;
  const summary = lock?.ledger?.summary;
  if (typeof summary !== 'object' || summary === null) return { entry: { name, efficiency: null }, readable: false };
  return { entry: { name, efficiency: Number.isFinite(summary.efficiency) ? summary.efficiency : null }, readable: true };
}

/** Best efficiency first; an employee with none comes last. */
function byEfficiency(a, b) {
  if (a.efficiency === null && b.efficiency === null) return byName(a, b);
  if (a.efficiency === null) return 1;
  if (b.efficiency === null) return -1;
  return a.efficiency - b.efficiency || byName(a, b);
}

function rankedEntry(ledger, predecessor) {
  const { summary } = ledger;
  return {
    name: ledger.employee.name,
    efficiency: summary.efficiency,
    acceptedPoints: summary.acceptedPoints,
    rejectedPoints: summary.rejectedPoints,
    unattributedEur: ledger.unattributed.eur,
    tokens: { ...summary.cost.tokens },
    lowerBound: summary.cost.lowerBound,
    predecessor,
  };
}

function unrankedEntry(ledger) {
  const { cost } = ledger.summary;
  return { name: ledger.employee.name, role: ledger.employee.role, eur: cost.eur, tokens: { ...cost.tokens }, lowerBound: cost.lowerBound };
}

/** The time of `value` in milliseconds, `NaN` when it is not text or not a date. */
const timeOf = value => (typeof value === 'string' && value !== '' ? Date.parse(value) : Number.NaN);

/**
 * The accepted issues of the ranked ledgers that cost most per size point, worst first.
 * With a period, only the issues whose row is dated in it: the ledger counts the points of the issues closed
 * in the period, so an issue closed earlier would put the period's cost over points it does not count.
 * An accepted issue still open is dated by its latest work, so in a period it is listed with points the ledger leaves out.
 */
function worstIssues(ledgers, from) {
  const worst = [];
  for (const ledger of ledgers) {
    for (const row of ledger.rows) {
      if (row.outcome !== 'accepted' || !(row.points > 0)) continue;
      if (from !== null && !(timeOf(row.date) >= from)) continue;
      worst.push({ ...row, employee: ledger.employee.name, eurPerPoint: row.cost.eur / row.points });
    }
  }
  worst.sort((a, b) => b.eurPerPoint - a.eurPerPoint || a.number - b.number || compareText(a.employee, b.employee));
  return worst.slice(0, WORST_ISSUES);
}

function sizesSet(ledgers) {
  const sizes = [];
  for (const ledger of ledgers) {
    for (const row of ledger.rows) if (row.size !== null) sizes.push({ number: row.number, size: row.size, employee: ledger.employee.name });
  }
  return sizes.sort((a, b) => a.number - b.number || compareText(a.employee, b.employee));
}

function plural(count, noun) {
  return `${count} ${noun}${count === 1 ? '' : 's'}`;
}

/** What the reader needs to know to judge the figures: the estimate, then each CLI, model and endpoint with no price, in that order. */
function dataNotes(ledgers, unreadableLocks) {
  const notes = [ESTIMATE_NOTE];

  const unknownClis = new Map();
  for (const { employee } of ledgers) {
    if (COUNTED_CLIS.has(employee.cli)) continue;
    unknownClis.set(employee.cli, [...(unknownClis.get(employee.cli) ?? []), employee.name]);
  }
  for (const cli of [...unknownClis.keys()].sort(compareText)) {
    notes.push(`Token usage of ${cli} is not read, so the costs of ${unknownClis.get(cli).sort(compareText).join(', ')} are lower bounds.`);
  }

  for (const model of unique(ledgers.flatMap(ledger => ledger.unpriced.models))) {
    notes.push(`Model ${model} has no price in the price list, so its usage is left out of the cost, which is a lower bound.`);
  }
  const unnamed = ledgers.reduce((sum, ledger) => sum + ledger.unpriced.unnamed, 0);
  if (unnamed > 0) notes.push(`${plural(unnamed, 'usage record')} ${unnamed === 1 ? 'has' : 'have'} no model name, so ${unnamed === 1 ? 'it is' : 'they are'} left out of the cost, which is a lower bound.`);
  for (const endpoint of unique(ledgers.flatMap(ledger => ledger.unpriced.endpoints))) {
    notes.push(`Generation endpoint ${endpoint} has no price in the price list, so its jobs are left out of the cost, which is a lower bound.`);
  }

  for (const { employee, predecessor } of unreadableLocks) {
    notes.push(`No readable record.lock for ${predecessor}, the predecessor of ${employee}, so no predecessor efficiency is shown.`);
  }

  const usage = ledgers.reduce((sum, ledger) => sum + ledger.undated.usage, 0);
  const jobs = ledgers.reduce((sum, ledger) => sum + ledger.undated.jobs, 0);
  if (usage > 0 || jobs > 0) {
    const parts = [usage > 0 ? plural(usage, 'usage record') : null, jobs > 0 ? plural(jobs, 'generation job') : null].filter(Boolean);
    notes.push(`${parts.join(' and ')} left out of this period because their time is unknown.`);
  }
  return notes;
}

/**
 * The review of `ledgers`, built the same way (`since` should be the one they were built with):
 * - `ranked`: per ranked role the median efficiency over the employees that have one, and each employee, best first;
 * - `unranked`: the cost and tokens of partner, producer, QA and playtester, which get no efficiency;
 * - `worstIssues`: the five accepted issues that cost most per point, each with its `employee` and `eurPerPoint`;
 * - `sizes`: every size set, with its employee;
 * - `notes`: how far the figures can be trusted;
 * - `memoryOverLimit`: the employees whose `memory.md` is larger than 12 KiB.
 * `predecessors` maps a predecessor's name to its parsed `record.lock`; `memoryBytes` an employee's name to the size of its `memory.md`.
 */
export function buildReview({ ledgers, predecessors, memoryBytes, prices, since }) {
  const from = since === null || since === undefined ? null : timeOf(since);
  if (Number.isNaN(from)) throw new Error(`since must be a date, got: ${since}`);

  const rankedLedgers = ledgers.filter(ledger => ledger.ranked);
  const unreadableLocks = [];
  const roles = new Map();
  for (const ledger of rankedLedgers) {
    const { entry, readable } = predecessorOf(ledger.employee, predecessors);
    if (!readable) unreadableLocks.push({ employee: ledger.employee.name, predecessor: entry.name });
    roles.set(ledger.employee.role, [...(roles.get(ledger.employee.role) ?? []), rankedEntry(ledger, entry)]);
  }
  const ranked = {};
  for (const role of [...roles.keys()].sort(compareText)) {
    const employees = roles.get(role).sort(byEfficiency);
    ranked[role] = { median: median(employees.map(entry => entry.efficiency).filter(efficiency => efficiency !== null)), employees };
  }

  return {
    since: since ?? null,
    priceListChecked: prices.checked,
    ranked,
    unranked: ledgers.filter(ledger => !ledger.ranked).map(unrankedEntry).sort(byName),
    worstIssues: worstIssues(rankedLedgers, from),
    sizes: sizesSet(ledgers),
    notes: dataNotes(ledgers, unreadableLocks.sort((a, b) => compareText(a.employee, b.employee))),
    memoryOverLimit: ledgers.map(ledger => ledger.employee.name).filter(name => (memoryBytes[name] ?? 0) > MEMORY_LIMIT_BYTES).sort(compareText),
  };
}
