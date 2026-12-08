import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/in_memory_ports.dart';
import '../support/progress_mother.dart';

void main() {
  test('should_return_guest_owner_when_no_session_is_stored', () async {
    final store = InMemorySessionStore();
    final clock = FakeClock();
    final player = CurrentPlayer(store, clock);

    final signedIn = await player.isSignedIn();
    final owner = await player.owner();

    expect(signedIn, isFalse);
    expect(owner.isGuest, isTrue);
    expect(owner, ProgressOwner.guest());
    expect(() => owner.userId, throwsStateError);
    await expectLater(player.session, throwsStateError);
  });

  test('should_return_account_owner_when_session_is_valid', () async {
    final store = InMemorySessionStore();
    final clock = FakeClock();
    final player = CurrentPlayer(store, clock);
    final auth = ProgressMother.authSession();

    await player.keep(auth);
    final owner = await player.owner();
    final active = await player.session();

    expect(await player.isSignedIn(), isTrue);
    expect(owner.isGuest, isFalse);
    expect(owner.userId, 'user-1');
    expect(owner, ProgressOwner.account('user-1'));
    expect(owner.hashCode, ProgressOwner.account('user-1').hashCode);
    expect(active.username, 'player1');
    expect(active.accessToken, 'token-abc');
    expect(active.userId, 'user-1');
    expect(active.expiresAt, auth.expiresAt);
  });

  test(
    'should_forget_session_and_fallback_to_guest_when_token_expires',
    () async {
      final store = InMemorySessionStore();
      final clock = FakeClock();
      final player = CurrentPlayer(store, clock);
      await player.keep(ProgressMother.authSession());

      clock.advance(const Duration(hours: 2));
      final owner = await player.owner();

      expect(owner.isGuest, isTrue);
      expect(await store.hasSession(), isFalse);
    },
  );

  test('should_clear_session_when_player_is_forgotten', () async {
    final store = InMemorySessionStore();
    final clock = FakeClock();
    final player = CurrentPlayer(store, clock);
    await player.keep(ProgressMother.authSession());

    await player.forget();

    expect(await player.isSignedIn(), isFalse);
  });

  test('should_refuse_the_owner_when_its_account_id_is_empty', () {
    const emptyId = '';

    void attempt() => ProgressOwner.account(emptyId);

    expect(
      attempt,
      throwsA(
        isA<InvalidValueError>().having((e) => e.check, 'check', 'owner-id'),
      ),
    );
  });

  test('should_refuse_the_auth_session_when_a_field_is_empty', () {
    const emptyUserId = '';

    void attempt() =>
        AuthSession(emptyUserId, 'user', 'tok', ProgressMother.baseTime);

    expect(
      attempt,
      throwsA(
        isA<InvalidValueError>().having((e) => e.check, 'check', 'auth-field'),
      ),
    );
  });

  test('should_refuse_the_auth_session_when_its_expiry_is_not_utc', () {
    final localTime = DateTime(2026, 12, 4);

    void attempt() => AuthSession('u', 'user', 'tok', localTime);

    expect(
      attempt,
      throwsA(
        isA<InvalidValueError>().having((e) => e.check, 'check', 'auth-utc'),
      ),
    );
  });
}
