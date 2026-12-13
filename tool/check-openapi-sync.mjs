#!/usr/bin/env node
/**
 * Verifies that the app's local copy of `docs/openapi.yaml` matches
 * `hexablock-api` `main` (C-26, decision P-3).
 *
 * Usage:
 *   node tool/check-openapi-sync.mjs            compare remote main against local copy (default)
 *   node tool/check-openapi-sync.mjs --update   download remote main and overwrite the local copy
 *   options:
 *     --url <raw url>      (default https://raw.githubusercontent.com/hexablock-ucab/hexablock-api/main/docs/openapi.yaml)
 *     --copy <file path>   (default packages/hexablock_adapters/test/contract/openapi.yaml)
 */
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

export const DEFAULT_SOURCE_URL =
  'https://raw.githubusercontent.com/hexablock-ucab/hexablock-api/main/docs/openapi.yaml';
export const DEFAULT_COPY_PATH = 'packages/hexablock_adapters/test/contract/openapi.yaml';

export function normalizeLineEndings(text) {
  return text.replace(/\r\n/g, '\n');
}

/**
 * Compares remote and local OpenAPI YAML contents after normalizing CRLF to LF.
 * Returns `{ inSync: true }` when equal, or details about the first differing line.
 */
export function compareOpenApi(remoteText, localText) {
  const remote = normalizeLineEndings(remoteText);
  const local = normalizeLineEndings(localText);
  if (remote === local) {
    return { inSync: true, lineCount: remote.split('\n').length };
  }

  const remoteLines = remote.split('\n');
  const localLines = local.split('\n');
  const maxLines = Math.max(remoteLines.length, localLines.length);
  for (let i = 0; i < maxLines; i += 1) {
    if (remoteLines[i] !== localLines[i]) {
      return {
        inSync: false,
        firstDiffLine: i + 1,
        remoteLine: remoteLines[i] ?? '<EOF>',
        localLine: localLines[i] ?? '<EOF>',
        remoteLineCount: remoteLines.length,
        localLineCount: localLines.length,
      };
    }
  }

  return {
    inSync: false,
    firstDiffLine: 1,
    remoteLine: '',
    localLine: '',
    remoteLineCount: remoteLines.length,
    localLineCount: localLines.length,
  };
}

async function fetchRemoteOpenApi(url) {
  const response = await fetch(url);
  if (!response.ok) {
    throw new Error(`Failed to fetch ${url}: HTTP ${response.status} ${response.statusText}`);
  }
  return response.text();
}

async function main(args) {
  const opt = (name, fallback) => (args.includes(name) ? args[args.indexOf(name) + 1] : fallback);
  const url = opt('--url', DEFAULT_SOURCE_URL);
  const copyRel = opt('--copy', DEFAULT_COPY_PATH);
  const copyAbs = path.resolve(copyRel);
  const update = args.includes('--update');

  const remoteText = await fetchRemoteOpenApi(url);

  if (update) {
    mkdirSync(path.dirname(copyAbs), { recursive: true });
    writeFileSync(copyAbs, normalizeLineEndings(remoteText), 'utf8');
    console.log(
      `Updated ${path.relative(process.cwd(), copyAbs)} from ${url} (${Buffer.byteLength(normalizeLineEndings(remoteText), 'utf8')} bytes).`,
    );
    return 0;
  }

  if (!existsSync(copyAbs)) {
    console.error(`Missing OpenAPI contract copy at ${copyRel}.`);
    console.error(
      `Run \`node tool/check-openapi-sync.mjs --update\` (or \`npm run sync:openapi\`) and commit ${copyRel}.`,
    );
    return 1;
  }

  const localText = readFileSync(copyAbs, 'utf8');
  const result = compareOpenApi(remoteText, localText);
  if (!result.inSync) {
    console.error(`The app's OpenAPI contract copy differs from ${url}:`);
    console.error(
      `  First difference at line ${result.firstDiffLine} (remote ${result.remoteLineCount} lines, local ${result.localLineCount} lines)`,
    );
    console.error(`  remote: ${result.remoteLine}`);
    console.error(`  local:  ${result.localLine}`);
    console.error(
      `\nTo update the copy, run \`node tool/check-openapi-sync.mjs --update\` (or \`npm run sync:openapi\`), verify \`flutter test\` in packages/hexablock_adapters, and commit ${copyRel}.`,
    );
    return 1;
  }

  console.log(`OpenAPI contract copy is in sync with ${url} (${result.lineCount} lines).`);
  return 0;
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  main(process.argv.slice(2))
    .then((code) => {
      process.exitCode = code;
    })
    .catch((error) => {
      console.error(error instanceof Error ? error.message : String(error));
      process.exitCode = 1;
    });
}
