import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/platform/shared_preferences_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  test(
    'should_read_back_a_text_when_it_was_written_through_the_plugin',
    () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final store = SharedPreferencesStore(SharedPreferencesAsync());

      final before = await store.contains('preferences.language');
      await store.write('preferences.language', 'en');

      expect(before, isFalse);
      expect(await store.contains('preferences.language'), isTrue);
      expect(await store.read('preferences.language'), 'en');
    },
  );
}
