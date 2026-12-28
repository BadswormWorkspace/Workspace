import { access, readdir } from 'node:fs/promises';

/** Helpers the transcript readers share: tolerant reads of folders and of fields the CLIs write. */

/** A token count as a whole number; anything that is not a positive finite number counts as 0. */
export const count = value => (Number.isFinite(value) && value > 0 ? Math.trunc(value) : 0);

/** A field that is a string, else `null`. */
export const text = value => (typeof value === 'string' ? value : null);

/** The entries of `dir`; a folder that is missing, or is not a folder, has none. Other errors propagate. */
export async function listDir(dir) {
  try {
    return await readdir(dir, { withFileTypes: true });
  } catch (error) {
    if (error.code === 'ENOENT' || error.code === 'ENOTDIR') return [];
    throw error;
  }
}

/** Whether `file` can be reached: false for a path that is not there. */
export const exists = file => access(file).then(() => true, () => false);
