import assert from 'node:assert/strict';
import { spawnSync, execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';

test('notation sync installs a complete tag and leaves the last good copy on a bad tag', (t) => {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'kubb-notation-'));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  const source = path.join(root, 'source');
  const assets = path.join(source, 'site/assets');
  const dest = path.join(root, 'vendor');
  fs.mkdirSync(assets, { recursive: true });
  fs.mkdirSync(dest);
  fs.writeFileSync(path.join(dest, 'README.md'), 'local notes');
  const git = (...args) => execFileSync('git', ['-C', source, '-c', 'user.name=Fixture',
    '-c', 'user.email=fixture@example.invalid', '-c', 'commit.gpgsign=false', '-c', 'tag.gpgsign=false', ...args]);
  git('init', '-q');
  const files = ['notation-parser.js', 'canonical.js', 'kubb.js'];
  for (const name of files) fs.writeFileSync(path.join(assets, name), name);
  git('add', 'site');
  git('commit', '-qm', 'complete');
  git('tag', 'complete');
  const commit = git('rev-parse', 'HEAD').toString().trim();

  fs.writeFileSync(path.join(assets, files[0]), 'new parser');
  fs.rmSync(path.join(assets, files[2]));
  git('commit', '-qam', 'incomplete');
  git('tag', 'incomplete');

  const script = fileURLToPath(new URL('../../tools/sync-notation.mjs', import.meta.url));
  const sync = (tag) => spawnSync(process.execPath, [script, source, tag, dest], { encoding: 'utf8' });
  const contents = () => Object.fromEntries(fs.readdirSync(dest).map(
    (name) => [name, fs.readFileSync(path.join(dest, name), 'utf8')]));
  const good = sync('complete');
  assert.equal(good.status, 0, good.stderr);
  const expected = Object.fromEntries(files.map((name) => [name, name]));
  expected.SOURCE = `complete\n${commit}\n`;
  expected['README.md'] = 'local notes';
  assert.deepEqual(contents(), expected);
  for (const tag of ['missing', 'incomplete']) {
    assert.notEqual(sync(tag).status, 0);
    assert.deepEqual(contents(), expected);
  }
});
