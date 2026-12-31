import { mkdtemp, rm, writeFile } from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';

// Runs a check once for each way a CLI is installed: on Windows an .exe starts
// directly and a .cmd script goes through PowerShell. The CLI is an empty file in
// its own folder, first in PATH, so the check never depends on this computer.
export async function withInstalledCli(name, check) {
  for (const extension of process.platform === 'win32' ? ['.exe', '.cmd'] : ['']) {
    const bin = await mkdtemp(path.join(os.tmpdir(), 'mrmak-installed-cli-'));
    const file = path.join(bin, name + extension), previous = process.env.PATH;
    await writeFile(file, '', { mode: 0o755 });
    process.env.PATH = bin;
    try { await check(file); }
    finally {
      if (previous === undefined) delete process.env.PATH; else process.env.PATH = previous;
      await rm(bin, { recursive: true, force: true });
    }
  }
}

// The whole launch as text: the program and its arguments, or the script PowerShell runs.
export function launchText(command) {
  const encoded = command.args.indexOf('-EncodedCommand');
  return encoded < 0 ? [command.file, ...command.args].join(' ') : Buffer.from(command.args[encoded + 1], 'base64').toString('utf16le');
}
