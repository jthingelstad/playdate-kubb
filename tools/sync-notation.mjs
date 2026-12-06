// make sync-notation: install the three files and their provenance as one directory.
// The README, license and package.json belong to this checkout and travel with them.
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';

const [source, tag, destination] = process.argv.slice(2);
const git = (args, options) => execFileSync('git', ['-C', source, ...args], options);
const commit = git(['rev-parse', '--verify', `refs/tags/${tag}^{commit}`], { encoding: 'utf8' }).trim();
const stage = fs.mkdtempSync(path.join(path.dirname(destination), '.sync-notation-'));
const next = path.join(stage, 'next');
const previous = path.join(stage, 'previous');
try {
  fs.cpSync(destination, next, { recursive: true });
  for (const name of ['notation-parser.js', 'canonical.js', 'kubb.js']) {
    const file = path.join(next, name);
    fs.rmSync(file, { force: true });
    const fd = fs.openSync(file, 'wx');
    try {
      git(['cat-file', 'blob', `${commit}:site/assets/${name}`], { stdio: ['ignore', fd, 'inherit'] });
    } finally {
      fs.closeSync(fd);
    }
  }
  fs.rmSync(path.join(next, 'SOURCE'), { force: true });
  fs.writeFileSync(path.join(next, 'SOURCE'), `${tag}\n${commit}\n`);

  fs.renameSync(destination, previous);
  try {
    fs.renameSync(next, destination);
  } catch (error) {
    fs.renameSync(previous, destination);
    throw error;
  }
  fs.rmSync(previous, { recursive: true });
} finally {
  // Keep the backup if the filesystem also refused the rollback.
  if (!fs.existsSync(previous)) fs.rmSync(stage, { recursive: true, force: true });
}
