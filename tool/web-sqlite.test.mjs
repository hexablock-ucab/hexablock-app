import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { lockedVersion, sha256, sources } from './fetch-web-sqlite.mjs';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const read = (...parts) => readFileSync(path.join(root, ...parts));

test('should_read_the_resolved_version_when_the_lockfile_lists_the_package', () => {
  const lock = '  drift:\n    dependency: "direct main"\n    source: hosted\n    version: "2.35.4"\n';

  const version = lockedVersion(lock, 'drift');

  assert.equal(version, '2.35.4');
});

test('should_match_the_lockfile_when_the_web_files_of_sqlite_are_committed', () => {
  const lock = read('pubspec.lock').toString('utf8');
  const manifest = JSON.parse(read('app', 'web', 'sqlite-web.json'));

  const wanted = sources(lock);

  for (const [name, source] of Object.entries(wanted)) {
    assert.equal(manifest[name].version, source.version, `${name} is stale: run node tool/fetch-web-sqlite.mjs`);
    assert.equal(sha256(read('app', 'web', name)), manifest[name].sha256, `${name} was changed by hand`);
  }
});
