import assert from 'node:assert/strict';
import { test } from 'node:test';

import { parseTokensCss, tokensSource } from './generate-ui.mjs';

test('should_parse_dark_and_light_tokens_when_reading_tokens_css', () => {
  const css = `
    :root {
      --bg: #0C0D0F;
      --line: rgba(255,255,255,0.09);
      --plate: #17191C;
      --font-body: "Geist", system-ui, sans-serif;
      --radius-s: 12px;
      --shadow-card: 0 10px 30px rgba(0,0,0,0.55);
    }
    :root[data-theme="light"] {
      --bg: #EEE9DF;
      --line: rgba(0,0,0,0.09);
    }
  `;

  const parsed = parseTokensCss(css);

  assert.equal(parsed.shared['font-body'], '"Geist", system-ui, sans-serif');
  assert.equal(parsed.shared['radius-s'], '12px');
  assert.equal(parsed.themes.dark.bg, '#0C0D0F');
  assert.equal(parsed.themes.dark.plate, '#17191C');
  assert.equal(parsed.themes.light.bg, '#EEE9DF');
  assert.equal(parsed.themes.light.plate, '#17191C');
  assert.equal(parsed.themes.dark['shadow-card'], undefined);
});

test('should_emit_argb_hex_constants_when_generating_dart_tokens', () => {
  const source = tokensSource({
    themes: {
      dark: { bg: '#0C0D0F', line: 'rgba(255,255,255,0.09)' },
      light: { bg: '#EEE9DF', line: 'rgba(0,0,0,0.09)' },
    },
  });

  assert.match(source, /'bg': 0xFF0C0D0F,/);
  assert.match(source, /'line': 0x17FFFFFF,/);
  assert.match(source, /'bg': 0xFFEEE9DF,/);
  assert.match(source, /'line': 0x17000000,/);
});
