#!/usr/bin/env node
/**
 * Draws the HexaBlock icon, the seven-hexagon logo of mockup 01 (docs/ui/src/01-home.html) in the
 * dark theme's colors (docs/ui/tokens.json), and writes it where the platforms look for it:
 * the web icons of app/web/ and the iOS app icon set. No dependencies: it rasterizes the polygons
 * and writes the PNG itself.
 *
 * Usage: node tool/generate-app-icons.mjs
 */
import { readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { crc32, deflateSync } from 'node:zlib';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const theme = JSON.parse(readFileSync(path.join(root, 'docs', 'ui', 'tokens.json'), 'utf8')).themes.dark;
const rgb = (token) => [1, 3, 5].map((i) => parseInt(theme[token].slice(i, i + 2), 16));

// Axial cells of a radius-1 hexagon and the token of each, as in the logo of the mockup.
const CELLS = [
  [0, 0, 'primary'], [1, -1, 'variant-lines'], [1, 0, 'variant-fit'], [0, 1, 'variant-sort'],
  [-1, 1, 'tile-red'], [-1, 0, 'merge-1024'], [0, -1, 'tile-green'],
];
const SQRT3 = Math.sqrt(3);
const GAP = 0.9; // each tile fills this share of its cell

/** Whether the point lies in the pointy-top hexagon of radius r centered at the origin. */
function inHexagon(x, y, r) {
  const ax = Math.abs(x);
  const ay = Math.abs(y);
  return ax <= (SQRT3 / 2) * r && ax / SQRT3 + ay <= r;
}

/** RGB pixels of the icon; `span` is the share of the side the logo takes. */
function draw(side, span) {
  const background = rgb('bg');
  // The logo is 3 hexagons wide (3·√3·r) and 5 radii tall.
  const r = (side * span) / (3 * SQRT3);
  const tiles = CELLS.map(([q, row, token]) => ({
    x: side / 2 + r * SQRT3 * (q + row / 2),
    y: side / 2 + r * 1.5 * row,
    color: rgb(token),
  }));
  const samples = 4;
  const pixels = Buffer.alloc(side * side * 3);
  for (let py = 0; py < side; py++) {
    for (let px = 0; px < side; px++) {
      const sum = [0, 0, 0];
      for (let sy = 0; sy < samples; sy++) {
        for (let sx = 0; sx < samples; sx++) {
          const x = px + (sx + 0.5) / samples;
          const y = py + (sy + 0.5) / samples;
          const tile = tiles.find((t) => inHexagon(x - t.x, y - t.y, r * GAP));
          const color = tile ? tile.color : background;
          for (let c = 0; c < 3; c++) sum[c] += color[c];
        }
      }
      for (let c = 0; c < 3; c++) pixels[(py * side + px) * 3 + c] = Math.round(sum[c] / samples ** 2);
    }
  }
  return pixels;
}

function chunk(type, data) {
  const body = Buffer.concat([Buffer.from(type, 'ascii'), data]);
  const out = Buffer.alloc(body.length + 8);
  out.writeUInt32BE(data.length, 0);
  body.copy(out, 4);
  out.writeUInt32BE(crc32(body) >>> 0, body.length + 4);
  return out;
}

/** An opaque 8-bit RGB PNG (iOS refuses an app icon with an alpha channel). */
function png(side, span) {
  const pixels = draw(side, span);
  const header = Buffer.alloc(13);
  header.writeUInt32BE(side, 0);
  header.writeUInt32BE(side, 4);
  header.set([8, 2, 0, 0, 0], 8);
  const lines = Buffer.alloc((side * 3 + 1) * side);
  for (let y = 0; y < side; y++) pixels.copy(lines, y * (side * 3 + 1) + 1, y * side * 3, (y + 1) * side * 3);
  return Buffer.concat([
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
    chunk('IHDR', header),
    chunk('IDAT', deflateSync(lines, { level: 9 })),
    chunk('IEND', Buffer.alloc(0)),
  ]);
}

const write = (file, side, span) => writeFileSync(path.join(root, file), png(side, span));

write('app/web/favicon.png', 48, 0.94);
write('app/web/icons/Icon-192.png', 192, 0.78);
write('app/web/icons/Icon-512.png', 512, 0.78);
// A maskable icon may be cropped to a circle of 80 % of its side.
write('app/web/icons/Icon-maskable-192.png', 192, 0.6);
write('app/web/icons/Icon-maskable-512.png', 512, 0.6);
write('app/web/icons/apple-touch-icon.png', 180, 0.76);

const iosSet = 'app/ios/Runner/Assets.xcassets/AppIcon.appiconset';
const { images } = JSON.parse(readFileSync(path.join(root, iosSet, 'Contents.json'), 'utf8'));
const written = new Set();
for (const image of images) {
  const side = Math.round(parseFloat(image.size) * parseInt(image.scale, 10));
  if (written.has(image.filename)) continue;
  written.add(image.filename);
  write(`${iosSet}/${image.filename}`, side, 0.76);
}
console.log(`Icons written: 6 for the web, ${written.size} for iOS.`);
