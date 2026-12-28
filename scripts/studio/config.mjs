import { readFile } from 'node:fs/promises';
import path from 'node:path';

/** The parent branches an issue's pull request must be merged into to count as accepted, when the studio config names none. */
export const DEFAULT_ACCEPTED_BASES = Object.freeze(['main']);

/**
 * The branches a merged pull request must have as its base to count as accepted: `acceptedBases` in `<studioDir>/config.json`.
 * The owner adds each game's parent branch there; work merged anywhere else earns no points. A missing config file or key means
 * `["main"]`. A file that is not JSON, or a key that is not a non-empty list of branch names, throws, because a silent fallback
 * would drop a game's points without a word.
 */
export async function readAcceptedBases(studioDir) {
  const file = path.join(studioDir, 'config.json');
  let source;
  try {
    source = await readFile(file, 'utf8');
  } catch (error) {
    if (error.code === 'ENOENT') return [...DEFAULT_ACCEPTED_BASES];
    throw error;
  }
  let config;
  try {
    config = JSON.parse(source);
  } catch {
    throw new Error(`${file} is not valid JSON.`);
  }
  const bases = config?.acceptedBases;
  if (bases === undefined) return [...DEFAULT_ACCEPTED_BASES];
  const isName = value => typeof value === 'string' && value !== '' && value === value.trim();
  if (!Array.isArray(bases) || bases.length === 0 || !bases.every(isName)) {
    throw new Error(`${file}: acceptedBases must be a list of branch names, for example ["main"].`);
  }
  return [...bases];
}
