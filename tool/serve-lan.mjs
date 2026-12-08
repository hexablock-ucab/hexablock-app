#!/usr/bin/env node
/**
 * Runs one `flutter run -d web-server` per browser and sends every key typed here to all of them
 * (tool/serve-lan.ps1). One server per browser because Flutter 3.47.8 attaches its debugger to the
 * first browser of a server only: with a second one on the same server, hot reload fails for both.
 *
 * Usage: node tool/serve-lan.mjs --phone-port 8080 --pc-port 8081
 */
import { spawn, spawnSync } from 'node:child_process';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const app = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', 'app');
const option = (name, fallback) => {
  const at = process.argv.indexOf(name);
  return at < 0 ? fallback : Number(process.argv[at + 1]);
};
const phonePort = option('--phone-port', 8080);
const pcPort = option('--pc-port', 8081);
const servers = [
  { name: 'phone', host: '0.0.0.0', port: phonePort },
  { name: 'pc', host: 'localhost', port: pcPort },
];

function start({ name, host, port }) {
  // --no-web-resources-cdn serves the rendering engine from this PC, so the phone needs no internet.
  const command = `flutter run -d web-server --web-hostname ${host} --web-port ${port} --no-web-resources-cdn`;
  const child = spawn(command, { cwd: app, shell: true, stdio: ['pipe', 'pipe', 'pipe'] });
  const print = (chunk) => {
    for (const line of chunk.toString().split(/\r?\n/)) {
      if (line.trim() && !line.includes(' available)')) console.log(`[${name}] ${line}`);
    }
  };
  child.stdout.on('data', print);
  child.stderr.on('data', print);
  return child;
}

// One at a time: two first builds of the same project would race on its build folders.
const children = [];
let running = 0;
let quitting = false;

/** Ends a child with everything it started: on Windows, killing the shell alone leaves Flutter alive. */
function killTree(child) {
  if (child.exitCode !== null) return;
  if (process.platform === 'win32') spawnSync('taskkill', ['/pid', String(child.pid), '/t', '/f']);
  else child.kill();
}

/** Asks every server to quit, and ends the ones that do not listen yet (still building). */
function quit(code = 0) {
  if (quitting) return;
  quitting = true;
  process.exitCode = code;
  for (const child of children) {
    if (child.exitCode === null) child.stdin.write('q');
  }
  setTimeout(() => {
    children.forEach(killTree);
    process.exit(code);
  }, 10000).unref();
}

function startNext() {
  const server = servers[children.length];
  if (!server) {
    console.log('Ready. r: hot reload, R: hot restart, q: quit (type it here; it reaches both).');
    return;
  }
  const child = start(server);
  children.push(child);
  running += 1;
  let ready = false;
  child.stdout.on('data', (chunk) => {
    if (!ready && !quitting && chunk.toString().includes('is being served at')) {
      ready = true;
      startNext();
    }
  });
  child.on('exit', (code) => {
    running -= 1;
    quit(code ?? 0);
    if (running === 0) process.exit(process.exitCode);
  });
}
startNext();

if (process.stdin.isTTY) process.stdin.setRawMode(true);
process.stdin.on('data', (data) => {
  const keys = data.toString();
  if (keys.includes('q') || keys.includes('\u0003')) {
    quit();
    return;
  }
  for (const child of children) child.stdin.write(keys);
});
