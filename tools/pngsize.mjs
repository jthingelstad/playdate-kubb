// Prints a PNG's size as WIDTHxHEIGHT from its IHDR chunk: the self-tests' frame check,
// on macOS and Linux alike (sips is macOS only).
import { readFileSync } from "node:fs";

const png = readFileSync(process.argv[2]);
console.log(`${png.readUInt32BE(16)}x${png.readUInt32BE(20)}`);
