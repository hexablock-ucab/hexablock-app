#!/usr/bin/env node
/**
 * A static file server for the release web build, for previews on the local network only
 * (tool/serve-lan-release.ps1). It names application/wasm, which browsers require to load
 * WebAssembly, asks them to revalidate, so a new build shows on the next reload, and serves the
 * part of a file they ask for, without which they do not play the sounds.
 *
 * Usage: node tool/serve-web.mjs <folder> [--port 8080]
 */
import { createReadStream, statSync } from 'node:fs';
import { createServer } from 'node:http';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

const TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.wav': 'audio/wav',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
};

/** The file a request path names inside `folder`, or null when it points outside it. */
export function fileFor(folder, url) {
  let pathname;
  try {
    pathname = decodeURIComponent(new URL(url, 'http://preview').pathname);
  } catch {
    return null;
  }
  const file = path.join(folder, pathname.endsWith('/') ? `${pathname}index.html` : pathname);
  return file.startsWith(path.join(folder, path.sep)) ? file : null;
}

/** The bytes a `Range` header asks for in a file of `size`, or null to serve it whole. */
export function partOf(range, size) {
  const [, from, to] = /^bytes=(\d*)-(\d*)$/.exec(range ?? '') ?? [];
  if (!from && !to) return null;
  const start = from ? Number(from) : Math.max(0, size - Number(to));
  const end = from && to ? Math.min(Number(to), size - 1) : size - 1;
  return start <= end ? { start, end } : null;
}

export function previewServer(folder) {
  const root = path.resolve(folder);
  return createServer((request, response) => {
    const file = fileFor(root, request.url);
    const stats = file && statSync(file, { throwIfNoEntry: false });
    if (!stats?.isFile()) {
      response.writeHead(404).end('Not found');
      return;
    }
    const part = partOf(request.headers.range, stats.size);
    response.writeHead(part ? 206 : 200, {
      'Content-Type': TYPES[path.extname(file)] ?? 'application/octet-stream',
      'Content-Length': part ? part.end - part.start + 1 : stats.size,
      'Accept-Ranges': 'bytes',
      'Cache-Control': 'no-cache',
      ...(part && { 'Content-Range': `bytes ${part.start}-${part.end}/${stats.size}` }),
    });
    createReadStream(file, part ?? {}).pipe(response);
  });
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [folder, ...rest] = process.argv.slice(2);
  const port = Number(rest[rest.indexOf('--port') + 1]) || 8080;
  if (!folder || !statSync(folder, { throwIfNoEntry: false })?.isDirectory()) {
    console.error('Usage: node tool/serve-web.mjs <folder> [--port 8080]');
    process.exit(1);
  }
  previewServer(folder).listen(port, '0.0.0.0', () => console.log(`Serving ${folder} on port ${port}. Ctrl+C stops.`));
}
