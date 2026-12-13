// Behavior tests for tool/check-readme.mjs.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { after, test } from 'node:test';
import { fileURLToPath } from 'node:url';

const script = path.join(path.dirname(fileURLToPath(import.meta.url)), 'check-readme.mjs');
const trees = [];

after(() => {
  for (const tree of trees) rmSync(tree, { recursive: true, force: true });
});

function check(readme) {
  const root = mkdtempSync(path.join(tmpdir(), 'check-readme-'));
  trees.push(root);
  mkdirSync(path.join(root, 'packages'));
  writeFileSync(path.join(root, 'packages', 'sample.dart'), '// header\nint add(int a, int b) {\n  return a + b;\n}\n');
  writeFileSync(path.join(root, 'other.md'), '# Other\n\n## A section\n');
  writeFileSync(path.join(root, 'README.md'), readme);
  const result = spawnSync(process.execPath, [script, '--root', root], { encoding: 'utf8' });
  return { code: result.status, output: result.stdout + result.stderr };
}

const excerpt = (range, body) =>
  `# Title\n\nExcerpt from [\`sample.dart#${range}\`](packages/sample.dart#${range}):\n\n\`\`\`dart\n${body}\n\`\`\`\n`;

test('should_pass_when_every_excerpt_link_and_path_matches_the_repository', () => {
  const { code, output } = check(
    `${excerpt('L2-L4', 'int add(int a, int b) {\n  return a + b;\n}')}\n[Other](other.md#a-section), [top](#title) and \`packages/sample.dart\`.\n`,
  );

  assert.equal(code, 0, output);
  assert.match(output, /1 excerpts/);
});

test('should_fail_when_an_excerpt_differs_from_the_linked_lines', () => {
  const { code, output } = check(excerpt('L1-L3', 'int add(int a, int b) {\n  return a + b;\n}'));

  assert.equal(code, 1);
  assert.match(output, /excerpt differs from packages\/sample\.dart#L1-L3/);
});

test('should_fail_when_a_link_or_an_image_target_does_not_exist', () => {
  const { code, output } = check('# Title\n\n[Missing](docs/missing.md) ![Diagram](docs/diagram.png)\n');

  assert.equal(code, 1);
  assert.match(output, /link target missing docs\/missing\.md/);
  assert.match(output, /link target missing docs\/diagram\.png/);
});

test('should_fail_when_an_anchor_does_not_resolve', () => {
  const { code, output } = check('# Title\n\n[Nowhere](#nowhere) and [Other](other.md#no-such-section)\n');

  assert.equal(code, 1);
  assert.match(output, /anchor missing #nowhere/);
  assert.match(output, /anchor no-such-section missing in other\.md/);
});

test('should_fail_when_a_cited_path_does_not_exist', () => {
  const { code, output } = check('# Title\n\nSee `packages/gone.dart`.\n');

  assert.equal(code, 1);
  assert.match(output, /path missing packages\/gone\.dart/);
});
