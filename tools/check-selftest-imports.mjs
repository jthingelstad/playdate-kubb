// The Simulator runs the scenarios discovered by make. Each must be imported once at startup.
import { readFileSync } from 'node:fs';

const expected = new Set(process.argv.slice(2));
const seen = new Set();
const main = readFileSync('source/main.lua', 'utf8');
for (const [, name] of main.matchAll(/^\s*import\s+["']selftest\/([^"']+)["']/gm)) {
  if (name === 'runner' || name.startsWith('_')) continue;
  if (!expected.has(name)) throw new Error(`Unknown scenario imported: ${name}`);
  if (seen.has(name)) throw new Error(`Scenario imported twice: ${name}`);
  seen.add(name);
}
for (const name of expected) {
  if (!seen.has(name)) throw new Error(`Missing scenario import: ${name}`);
}
console.log(`Verified imports for ${seen.size} Simulator scenarios`);
