import { test } from 'node:test';
import assert from 'node:assert/strict';
import path from 'node:path';

import { fileFor, partOf } from './serve-web.mjs';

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

test('should_serve_the_part_a_player_asks_for_when_a_sound_plays', () => {
  const ranges = ['bytes=0-', 'bytes=0-1', 'bytes=90-500', 'bytes=-10'];

  const parts = ranges.map((range) => partOf(range, 100));

  assert.deepEqual(parts, [
    { start: 0, end: 99 },
    { start: 0, end: 1 },
    { start: 90, end: 99 },
    { start: 90, end: 99 },
  ]);
});

test('should_serve_the_whole_file_when_the_part_makes_no_sense', () => {
  const ranges = [undefined, 'bytes=', 'bytes=100-', 'bytes=5-2', 'lines=0-1'];

  const parts = ranges.map((range) => partOf(range, 100));

  assert.deepEqual(parts, [null, null, null, null, null]);
});
