import assert from 'node:assert/strict';
import test from 'node:test';

import { compareOpenApi } from './check-openapi-sync.mjs';

test('compareOpenApi reports inSync when remote and local YAML match with LF or CRLF', () => {
  const remote = 'openapi: 3.1.0\ninfo:\n  title: HexaBlock Suite API\n';
  const localCrlf = 'openapi: 3.1.0\r\ninfo:\r\n  title: HexaBlock Suite API\r\n';

  const result = compareOpenApi(remote, localCrlf);

  assert.equal(result.inSync, true);
  assert.equal(result.lineCount, 4);
});

test('compareOpenApi reports the first differing line when the copy drifts from main', () => {
  const remote = 'openapi: 3.1.0\ninfo:\n  version: 1.1.0\n';
  const local = 'openapi: 3.1.0\ninfo:\n  version: 1.0.0\n';

  const result = compareOpenApi(remote, local);

  assert.equal(result.inSync, false);
  assert.equal(result.firstDiffLine, 3);
  assert.equal(result.remoteLine, '  version: 1.1.0');
  assert.equal(result.localLine, '  version: 1.0.0');
});
