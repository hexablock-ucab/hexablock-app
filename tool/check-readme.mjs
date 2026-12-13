#!/usr/bin/env node
/**
 * Quality gate: the README says only what the repository shows.
 *
 *  1. A line `Excerpt from [..](file#La-Lb):` followed by a fenced block is a
 *     code excerpt: the block must be exactly lines a to b of that file.
 *  2. Every relative link and image target exists, and every `#anchor` resolves
 *     to a heading of the README or of the linked Markdown file.
 *  3. Every backticked path under a known top-level folder exists.
 *
 * Usage: node tool/check-readme.mjs [--root <dir>]
 * Exit code 1 lists every difference with its README line.
 */
import { existsSync, readFileSync, statSync } from 'node:fs';
import path from 'node:path';

const args = process.argv.slice(2);
const root = path.resolve(args.includes('--root') ? args[args.indexOf('--root') + 1] : '.');
const FOLDERS = 'app|packages|docs|tool|levels|odd|\\.github';

const read = (file) => readFileSync(file, 'utf8').replace(/\r\n/g, '\n').split('\n');
// GitHub's anchor rule: lower case, no punctuation, spaces become hyphens.
const slug = (heading) =>
  heading
    .toLowerCase()
    .replace(/[`*_]/g, '')
    .replace(/[^\p{L}\p{N} -]/gu, '')
    .trim()
    .replace(/ /g, '-');
const headingSlugs = (lines) =>
  new Set(lines.filter((line) => /^#{1,6} /.test(line)).map((line) => slug(line.replace(/^#+ /, ''))));

const readmePath = path.join(root, 'README.md');
if (!existsSync(readmePath)) {
  console.error('README.md not found');
  process.exit(1);
}
const lines = read(readmePath);
const failures = [];

// 1. Excerpts.
const caption = /^Excerpt from \[[^\]]*\]\(([^)#\s]+)#L(\d+)-L(\d+)\):$/;
let excerpts = 0;
for (let i = 0; i < lines.length; i += 1) {
  const match = caption.exec(lines[i].trim());
  if (!match) continue;
  const [, target, first, last] = match;
  let start = i + 1;
  while (start < lines.length && lines[start].trim() === '') start += 1;
  if (!lines[start]?.startsWith('```')) continue;
  const block = [];
  for (let j = start + 1; j < lines.length && !lines[j].startsWith('```'); j += 1) block.push(lines[j]);

  excerpts += 1;
  const file = path.join(root, target);
  if (!existsSync(file)) continue; // reported as a missing link target below
  if (read(file).slice(first - 1, Number(last)).join('\n') !== block.join('\n')) {
    failures.push(`README:${i + 1} excerpt differs from ${target}#L${first}-L${last}`);
  }
}

// 2. Links, images and anchors.
const ownAnchors = headingSlugs(lines);
let links = 0;
for (const [index, line] of lines.entries()) {
  for (const [, target] of line.matchAll(/\]\(([^)\s]+)\)/g)) {
    if (/^(https?:|mailto:)/.test(target)) continue;
    links += 1;
    const [targetPath, anchor] = target.split('#');
    if (targetPath === '') {
      if (!ownAnchors.has(anchor)) failures.push(`README:${index + 1} anchor missing ${target}`);
      continue;
    }
    const file = path.join(root, decodeURIComponent(targetPath));
    if (!existsSync(file)) {
      failures.push(`README:${index + 1} link target missing ${target}`);
      continue;
    }
    if (anchor && file.endsWith('.md') && statSync(file).isFile() && !headingSlugs(read(file)).has(anchor)) {
      failures.push(`README:${index + 1} anchor ${anchor} missing in ${targetPath}`);
    }
  }
}

// 3. Backticked repository paths.
const pathPattern = new RegExp(`\`((?:${FOLDERS})/[A-Za-z0-9_./-]+)\``, 'g');
let paths = 0;
for (const [index, line] of lines.entries()) {
  for (const [, cited] of line.matchAll(pathPattern)) {
    paths += 1;
    if (!existsSync(path.join(root, cited))) failures.push(`README:${index + 1} path missing ${cited}`);
  }
}

if (failures.length > 0) {
  console.error(`README check failed (${failures.length}):\n${failures.join('\n')}`);
  process.exit(1);
}
console.log(`README OK: ${excerpts} excerpts, ${links} links and images, ${paths} paths checked.`);
