import { test } from 'node:test';
import assert from 'node:assert/strict';
import path from 'node:path';

import { fileFor } from './serve-web.mjs';

const folder = path.resolve('build', 'web');

test('should_serve_the_index_when_the_root_is_asked_for', () => {
  const url = '/';

  const file = fileFor(folder, url);

  assert.equal(file, path.join(folder, 'index.html'));
});

test('should_serve_nothing_when_the_path_leaves_the_folder', () => {
  const urls = ['/..%2f..%2fsecret.txt', '/%2e%2e%5c%2e%2e%5csecret.txt', '/%E0%A4%A'];

  const files = urls.map((url) => fileFor(folder, url));

  for (const file of files) {
    assert.ok(file === null || file.startsWith(folder + path.sep), String(file));
  }
});
