import { readFile } from 'node:fs/promises';
import path from 'node:path';

const COLUMNS = ['name', 'role', 'cli', 'model', 'hired', 'worktree', 'predecessor'];
const INTRO = 'Active employees. The producer proposes each change on the board; the owner confirms it.';
const ROLE_NAME = /^[a-z][a-z0-9-]*$/;
/** What an employee may be called: it names a folder, a label and a worktree. */
export const EMPLOYEE_NAME = /^[a-z][a-z0-9-]{1,31}$/;

function cells(line) {
  return line.trim().replace(/^\|/, '').replace(/\|$/, '').split('|').map(cell => cell.trim());
}

/** Read the roster table; `-` in the predecessor column means no predecessor. */
export function parseRoster(markdown) {
  const lines = markdown.split(/\r?\n/);
  const start = lines.findIndex(line => line.trimStart().startsWith('|'));
  if (start < 0 || cells(lines[start]).join('|') !== COLUMNS.join('|')) {
    throw new Error(`Roster header must be: | ${COLUMNS.join(' | ')} |`);
  }
  let first = start + 1;
  if (first < lines.length && cells(lines[first]).every(cell => /^:?-{3,}:?$/.test(cell))) first += 1;
  const employees = [];
  for (const line of lines.slice(first)) {
    if (!line.trimStart().startsWith('|')) continue;
    const row = cells(line);
    if (row.length !== COLUMNS.length) throw new Error(`Roster row needs ${COLUMNS.length} cells: ${line.trim()}`);
    const employee = Object.fromEntries(COLUMNS.map((column, at) => [column, row[at]]));
    employee.predecessor = employee.predecessor === '-' ? null : employee.predecessor;
    employees.push(employee);
  }
  return employees;
}

/** The employees of `<studio>/roster.md`; a missing file is an error, an empty roster is not. */
export async function readRoster(studioDir) {
  const file = path.join(studioDir, 'roster.md');
  let markdown;
  try {
    markdown = await readFile(file, 'utf8');
  } catch (error) {
    if (error.code === 'ENOENT') throw new Error(`No roster at ${file}.`);
    throw error;
  }
  return parseRoster(markdown);
}

/** Write the roster file; parseRoster(formatRoster(x)) gives x back. */
export function formatRoster(employees) {
  const rows = employees.map(employee => {
    const values = COLUMNS.map(column => {
      if (column === 'predecessor') return employee.predecessor ?? '-';
      const value = employee[column];
      if (value === undefined || value === null || String(value).trim() === '') {
        throw new Error(`Roster ${column} is required for every employee: ${JSON.stringify(employee)}`);
      }
      return String(value);
    });
    values.forEach((value, at) => {
      if (/[|\r\n]/.test(value)) throw new Error(`Roster ${COLUMNS[at]} cannot contain "|" or a line break: ${value}`);
    });
    return `| ${values.join(' | ')} |`;
  });
  const header = `| ${COLUMNS.join(' | ')} |`;
  const separator = `| ${COLUMNS.map(() => '---').join(' | ')} |`;
  return `${[INTRO, '', header, separator, ...rows].join('\n')}\n`;
}

/** Read `<studio>/roles/<role>.md`; `ranked` comes from its front matter. */
export async function readRole(studioDir, role) {
  if (!ROLE_NAME.test(role)) throw new Error(`Unknown role: ${role}`);
  let text;
  try {
    text = await readFile(path.join(studioDir, 'roles', `${role}.md`), 'utf8');
  } catch (error) {
    if (error.code === 'ENOENT') throw new Error(`Unknown role: ${role}`);
    throw error;
  }
  const match = /^---\r?\n([\s\S]*?)\r?\n---(?:\r?\n|$)/.exec(text);
  if (!match) throw new Error(`Role ${role} has no front matter`);
  const meta = Object.fromEntries(
    match[1].split(/\r?\n/).filter(Boolean).map(line => {
      const at = line.indexOf(':');
      return [line.slice(0, at).trim(), line.slice(at + 1).trim()];
    }),
  );
  if (meta.role !== role) throw new Error(`Role ${role} declares role: ${meta.role}`);
  if (meta.ranked !== 'true' && meta.ranked !== 'false') throw new Error(`Role ${role} needs ranked: true or false`);
  return { role: meta.role, ranked: meta.ranked === 'true', text };
}
