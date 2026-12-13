// Tests of the architecture rules (tool/architecture-rules.json). Run: node --test "tool/**/*.test.mjs"
import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';

const { rules } = JSON.parse(fs.readFileSync(new URL('./architecture-rules.json', import.meta.url), 'utf8'));
const forbids = (ruleId, line) =>
  rules.find((r) => r.id === ruleId).forbidden.some((f) => new RegExp(f.pattern).test(line));

test('should_refuse_an_import_of_the_app_when_the_file_is_an_adapter', () => {
  assert.equal(forbids('adapters-do-not-import-the-app', "import 'package:hexablock_app/composition_root.dart';"), true);
});

test('should_allow_an_import_of_the_application_layer_when_the_file_is_an_adapter', () => {
  assert.equal(
    forbids('adapters-do-not-import-the-app', "import 'package:hexablock_application/hexablock_application.dart';"),
    false,
  );
});

test('should_refuse_an_import_of_the_application_layer_when_the_file_is_in_the_domain', () => {
  assert.equal(
    forbids('domain-is-pure-dart', "import 'package:hexablock_application/hexablock_application.dart';"),
    true,
  );
});

test('should_refuse_a_literal_duration_when_the_file_is_outside_onix_motion', () => {
  assert.equal(
    forbids('no-literal-durations-outside-onix-motion', 'duration: const Duration(milliseconds: 180),'),
    true,
  );
});
