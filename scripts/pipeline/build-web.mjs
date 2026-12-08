import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';

const distDir = path.resolve('dist');
fs.rmSync(distDir, { recursive: true, force: true });

const args = [
  'build',
  'web',
  '--release',
  '--no-web-resources-cdn',
  '--no-wasm-dry-run',
  '--output',
  distDir,
];

const isWindows = process.platform === 'win32';
const result = spawnSync(isWindows ? 'flutter.bat' : 'flutter', args, {
  stdio: 'inherit',
  shell: isWindows,
});

if (result.error) {
  process.stderr.write(`${result.error.message}\n`);
  process.exit(1);
}

process.exit(result.status ?? 1);
