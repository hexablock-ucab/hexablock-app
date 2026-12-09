import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

// Flutter's template grants INTERNET only to the debug and profile builds.
test('should_ask_for_the_internet_permission_when_the_app_is_built_for_release', () => {
  const manifest = readFileSync('app/android/app/src/main/AndroidManifest.xml', 'utf8');

  assert.match(manifest, /<uses-permission android:name="android\.permission\.INTERNET"\/>/);
});
