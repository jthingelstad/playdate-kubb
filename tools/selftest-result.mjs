// Check one Simulator run using its marker in Disk/Data and its captured frames in out.
import { copyFileSync, existsSync, mkdirSync, readFileSync } from 'node:fs';
import { basename, join } from 'node:path';

const [scenario, data, out, code, elapsed, timeout] = process.argv.slice(2);
const marker = join(data, 'selftest', scenario + '.done');
const prefix = 'selftest ' + scenario + ': ';
const log = 'build/selftest/' + scenario + '.log';

function checkFrame(name, want) {
  const path = join(out, name);
  if (!existsSync(path)) throw new Error('missing ' + name);
  const png = readFileSync(path);
  const got = png.length >= 24 ? `${png.readUInt32BE(16)}x${png.readUInt32BE(20)}` : 'truncated';
  if (got !== want) throw new Error(`${name} is ${got}, want ${want}`);
  console.log('  ' + name + ' ' + got);
}

function fail(error) {
  console.error(prefix + error.message);
  process.exitCode = 1;
}

function check() {
  const status = existsSync(marker) ? readFileSync(marker, 'utf8').trimEnd() : null;
  if (code === '124' || code === '137') {
    if (!status?.startsWith('DONE')) throw new Error(`TIMEOUT after ${timeout}s (log: ${log})`);
    console.log(prefix + `the Simulator hung after DONE (exit ${code}); counted by its marker`);
  }
  if (status === null) throw new Error(`no marker (Simulator exit ${code}; log: ${log})`);
  copyFileSync(marker, join(out, basename(marker)));
  if (!status.startsWith('DONE')) throw new Error(status);
  const count = Number(status.match(/\bframes=(\d+)/)?.[1]);
  if (!Number.isSafeInteger(count) || count < 1) throw new Error('no frames saved');

  for (let frame = 1; frame <= count; frame++) {
    const base = scenario + '-' + String(frame).padStart(2, '0');
    for (const [suffix, want] of [['.png', '400x240'], ['@2x.png', '800x480']]) {
      try {
        checkFrame(base + suffix, want);
      } catch (error) {
        fail(error);
      }
    }
  }
  console.log(prefix + `${status} in ${elapsed}s`);
  const file = status.match(/ file=(\S+)/)?.[1];
  if (file) {
    const games = join(out, 'games');
    mkdirSync(games, { recursive: true });
    copyFileSync(join(data, file), join(games, basename(file)));
  }
}

try {
  check();
} catch (error) {
  fail(error);
}
