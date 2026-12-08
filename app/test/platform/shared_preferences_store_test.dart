import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/platform/shared_preferences_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late SharedPreferencesStore store;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    store = SharedPreferencesStore(SharedPreferencesAsync());
  });

  test('should_hold_no_text_when_nothing_was_written', () async {
    const key = 'preferences.language';

    final held = await store.contains(key);

    expect(held, isFalse);
  });

  test(
    'should_read_back_a_text_when_it_was_written_through_the_plugin',
    () async {
      const key = 'preferences.language';

      await store.write(key, 'en');

      expect(await store.contains(key), isTrue);
      expect(await store.read(key), 'en');
    },
  );
}
