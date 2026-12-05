import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';

const checker = fileURLToPath(new URL('../../tools/selftest-result.mjs', import.meta.url));
function fixture(t) {
  const dir = mkdtempSync(join(tmpdir(), 'playdate-result-'));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  const data = join(dir, 'Data');
  const out = join(dir, 'out');
  mkdirSync(join(data, 'selftest'), { recursive: true });
  mkdirSync(out);
  const marker = join(data, 'selftest', 'shot.done');
  function frame(name, width, height) {
    const header = Buffer.alloc(24);
    header.writeUInt32BE(width, 16);
    header.writeUInt32BE(height, 20);
    writeFileSync(join(out, name), header);
  }
  function run(code) {
    return spawnSync(process.execPath, [checker, 'shot', data, out, code, '4', '300'], { encoding: 'utf8' });
  }
  return { data, out, marker, frame, run };
}

test('a timeout after DONE keeps the marker, both frame sizes and the game for the notation gate', t => {
  const f = fixture(t);
  const done = 'DONE shot frames=1 file=games/one.txt\n';
  writeFileSync(f.marker, done);
  f.frame('shot-01.png', 400, 240);
  f.frame('shot-01@2x.png', 800, 480);
  mkdirSync(join(f.data, 'games'));
  writeFileSync(join(f.data, 'games/one.txt'), 'game bytes\n');
  const { status, stdout, stderr } = f.run('124');
  assert.equal(status, 0, stderr);
  assert.match(stdout, /hung after DONE/);
  assert.equal(readFileSync(join(f.out, 'shot.done'), 'utf8'), done);
  assert.equal(readFileSync(join(f.out, 'games/one.txt'), 'utf8'), 'game bytes\n');
});

test('a missing marker fails even on a clean Simulator exit', t => {
  const f = fixture(t);
  const clean = f.run('0');
  assert.equal(clean.status, 1);
  assert.match(clean.stderr, /no marker \(Simulator exit 0/);
  const timeout = f.run('137');
  assert.equal(timeout.status, 1);
  assert.match(timeout.stderr, /TIMEOUT after 300s/);
});

test('a FAIL marker and a capture with the wrong dimensions fail the scenario', t => {
  const f = fixture(t);
  writeFileSync(f.marker, 'FAIL shot: no release\n');
  const failed = f.run('0');
  assert.equal(failed.status, 1);
  assert.match(failed.stderr, /FAIL shot: no release/);
  writeFileSync(f.marker, 'DONE shot frames=1\n');
  f.frame('shot-01.png', 400, 240);
  f.frame('shot-01@2x.png', 400, 240);
  const badFrame = f.run('0');
  assert.equal(badFrame.status, 1);
  assert.match(badFrame.stderr, /shot-01@2x.png is 400x240, want 800x480/);
});
