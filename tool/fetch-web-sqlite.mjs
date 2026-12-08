#!/usr/bin/env node
/**
 * Brings the two files drift needs on the web into app/web/:
 *   sqlite3.wasm     SQLite compiled to WebAssembly, from the release of simolus3/sqlite3.dart
 *   drift_worker.js  the web worker of drift, from the release of simolus3/drift
 * The versions are the ones pubspec.lock resolves, so run this after upgrading drift or sqlite3.
 * app/web/sqlite-web.json records what was downloaded; tool/web-sqlite.test.mjs checks in CI that
 * the files still match it and that it still matches pubspec.lock.
 *
 * Usage: node tool/fetch-web-sqlite.mjs
 */
import { createHash } from 'node:crypto';
import { readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

/** The version pubspec.lock resolves for a hosted package. */
export function lockedVersion(lock, name) {
  const entry = new RegExp(`^  ${name}:\r?\n(?: {4}.*\r?\n)*? {4}version: "([^"]+)"`, 'm').exec(lock);
  if (!entry) throw new Error(`pubspec.lock does not resolve "${name}"`);
  return entry[1];
}

/** Where each file comes from, for the versions of the lockfile. */
export function sources(lock) {
  const drift = lockedVersion(lock, 'drift');
  const sqlite3 = lockedVersion(lock, 'sqlite3');
  return {
    'sqlite3.wasm': {
      package: 'sqlite3',
      version: sqlite3,
      url: `https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-${sqlite3}/sqlite3.wasm`,
    },
    'drift_worker.js': {
      package: 'drift',
      version: drift,
      url: `https://github.com/simolus3/drift/releases/download/drift-${drift}/drift_worker.js`,
    },
  };
}

export const sha256 = (bytes) => createHash('sha256').update(bytes).digest('hex');

async function main() {
  const wanted = sources(readFileSync(path.join(root, 'pubspec.lock'), 'utf8'));
  const manifest = {};
  for (const [name, source] of Object.entries(wanted)) {
    const response = await fetch(source.url);
    if (!response.ok) throw new Error(`${source.url} answered ${response.status}`);
    const bytes = Buffer.from(await response.arrayBuffer());
    writeFileSync(path.join(root, 'app', 'web', name), bytes);
    manifest[name] = { ...source, sha256: sha256(bytes) };
    console.log(`${name}  ${source.package} ${source.version}  ${bytes.length} bytes`);
  }
  writeFileSync(path.join(root, 'app', 'web', 'sqlite-web.json'), `${JSON.stringify(manifest, null, 2)}\n`);
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  await main();
}
