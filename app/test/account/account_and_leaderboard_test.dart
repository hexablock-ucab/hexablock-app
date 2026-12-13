import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/screen_keys.dart';

import '../support/app_test_api.dart';

void main() {
  testWidgets(
    'should_sign_in_and_show_signed_in_account_when_credentials_are_valid',
    (tester) async {
      final api = AppTestApi(tester)
        ..givenASmallPhone()
        ..givenBackend((req) async {
          if (req.uri.path.endsWith('/auth/login')) {
            return (
              statusCode: 200,
              headers: const <String, String>{},
              body: jsonEncode({
                'success': true,
                'data': {
                  'user': {
                    'userId': '550e8400-e29b-41d4-a716-446655440000',
                    'email': 'valentina@example.com',
                    'username': 'valen',
                    'role': 'PLAYER',
                  },
                  'accessToken': 'jwt-valen',
                  'tokenType': 'Bearer',
                  'expiresIn': 604800,
                },
                'meta': {'timestamp': '2026-12-08T12:00:00.000Z'},
              }),
            );
          }
          if (req.uri.path.endsWith('/levels')) {
            return (
              statusCode: 200,
              headers: const <String, String>{},
              body: jsonEncode({
                'success': true,
                'data': {
                  'syncedAt': '2026-12-08T12:00:00.000Z',
                  'levels': const <Object>[],
                },
                'meta': {'timestamp': '2026-12-08T12:00:00.000Z'},
              }),
            );
          }
          final body = jsonDecode(req.body!) as Map<String, Object?>;
          final gameId = body['gameId']! as String;
          final endless = gameId == 'hexa-lines' || gameId == 'hexa-merge';
          return (
            statusCode: 200,
            headers: const <String, String>{},
            body: jsonEncode({
              'success': true,
              'data': endless
                  ? {
                      'gameId': gameId,
                      'progressMode': 'ENDLESS',
                      'stats': null,
                      'achievedAt': null,
                    }
                  : {
                      'gameId': gameId,
                      'progressMode': 'LEVELS',
                      'levels': const <Object>[],
                    },
              'meta': {'timestamp': '2026-12-08T12:00:00.000Z'},
            }),
          );
        });

      await api.whenThePlayerStartsTheApp();
      await api.whenThePlayerOpensTheAccount();
      api.thenTheAccountScreenIsShown();
      await api.whenThePlayerEnters(
        ScreenKeys.accountEmailField,
        'valentina@example.com',
      );
      await api.whenThePlayerEnters(
        ScreenKeys.accountPasswordField,
        'correct horse battery staple',
      );
      await api.whenThePlayerSubmitsTheAccountForm();

      api.thenTheHomeScreenIsShown();
      api.thenNothingOverflows();

      // Re-opening account shows signed-in state with Sign out button.
      await api.whenThePlayerOpensTheAccount();
      expect(find.byKey(ScreenKeys.accountSignOutButton), findsOneWidget);
      expect(find.textContaining('valen'), findsOneWidget);
      api.thenNothingOverflows();
    },
  );

  testWidgets(
    'should_display_create_account_form_and_fit_360dp_when_switching_tabs',
    (tester) async {
      final api = AppTestApi(tester)..givenASmallPhone();

      await api.whenThePlayerStartsTheApp();
      await api.whenThePlayerOpensTheAccount();
      await api.whenThePlayerPicksCreateAccount();

      expect(find.byKey(ScreenKeys.accountUsernameField), findsOneWidget);
      expect(find.byKey(ScreenKeys.accountEmailField), findsOneWidget);
      expect(find.byKey(ScreenKeys.accountPasswordField), findsOneWidget);
      api.thenNothingOverflows();
    },
  );

  testWidgets(
    'should_render_endless_and_level_leaderboards_when_online_and_offline_notice_when_offline',
    (tester) async {
      final api = AppTestApi(tester)
        ..givenASmallPhone()
        ..givenBackend((req) async {
          if (req.uri.path.endsWith('/levels')) {
            return (
              statusCode: 200,
              headers: const <String, String>{},
              body: jsonEncode({
                'success': true,
                'data': {
                  'syncedAt': '2026-12-08T12:00:00.000Z',
                  'levels': const <Object>[],
                },
                'meta': {'timestamp': '2026-12-08T12:00:00.000Z'},
              }),
            );
          }
          if (req.uri.path.contains('/leaderboards/hexa-fit')) {
            return (
              statusCode: 200,
              headers: const <String, String>{},
              body: jsonEncode({
                'success': true,
                'data': {
                  'gameId': 'hexa-fit',
                  'levelId': 'hexa-fit-001',
                  'entries': [
                    {
                      'rank': 1,
                      'userId': '660e8400-e29b-41d4-a716-446655440001',
                      'username': 'andrea_k',
                      'stats': {'stars': 3, 'moves': 9, 'seconds': 38},
                      'achievedAt': '2026-12-01T10:00:00.000Z',
                    },
                  ],
                },
                'meta': {
                  'timestamp': '2026-12-08T12:00:00.000Z',
                  'pagination': {'limit': 50, 'offset': 0, 'total': 1},
                },
              }),
            );
          }
          return (
            statusCode: 200,
            headers: const <String, String>{},
            body: jsonEncode({
              'success': true,
              'data': {
                'gameId': 'hexa-lines',
                'progressMode': 'ENDLESS',
                'entries': [
                  {
                    'rank': 1,
                    'userId': '550e8400-e29b-41d4-a716-446655440000',
                    'username': 'luisgm',
                    'stats': {'score': 18420},
                    'achievedAt': '2026-11-21T10:00:00.000Z',
                  },
                ],
              },
              'meta': {
                'timestamp': '2026-12-08T12:00:00.000Z',
                'pagination': {'limit': 50, 'offset': 0, 'total': 1},
              },
            }),
          );
        });

      await api.whenThePlayerStartsTheApp();
      await api.whenThePlayerOpensTheLeaderboard();
      api.thenTheLeaderboardScreenIsShown();
      expect(find.text('luisgm'), findsOneWidget);
      expect(find.text('18 420'), findsOneWidget);
      api.thenNothingOverflows();

      await api.whenThePlayerPicksLeaderboardGame('hexa-fit');
      expect(find.text('andrea_k'), findsOneWidget);
      expect(find.byKey(ScreenKeys.leaderboardByLevelTab), findsOneWidget);
      api.thenNothingOverflows();
    },
  );

  testWidgets(
    'should_show_offline_notice_when_opening_leaderboard_without_connection',
    (tester) async {
      final api = AppTestApi(tester)..givenASmallPhone();

      await api.whenThePlayerStartsTheApp();
      await api.whenThePlayerOpensTheLeaderboard();

      api.thenTheLeaderboardScreenIsShown();
      expect(find.byKey(ScreenKeys.leaderboardOfflineCard), findsOneWidget);
      api.thenNothingOverflows();
    },
  );

  testWidgets(
    'should_show_the_ranking_loaded_before_with_its_time_when_offline',
    (tester) async {
      final api = AppTestApi(tester)
        ..givenASmallPhone()
        ..givenARankingOf(players: 3);
      await api.whenThePlayerStartsTheApp();
      await api.whenThePlayerOpensTheLeaderboard();
      api.thenTheRankingSaysItIsOld(old: false);

      api.givenTheNetworkDrops();
      await api.whenThePlayerPicksLeaderboardGame('hexa-merge');
      expect(find.byKey(ScreenKeys.leaderboardOfflineCard), findsOneWidget);
      await api.whenThePlayerPicksLeaderboardGame('hexa-lines');

      api.thenTheRankingSaysItIsOld(old: true);
      expect(find.byKey(ScreenKeys.leaderboardOfflineCard), findsNothing);
      api.thenNothingOverflows();

      await api.whenTheNetworkReturns();
      api.thenTheRankingSaysItIsOld(old: false);
    },
  );

  testWidgets(
    'should_invite_a_guest_to_the_account_when_the_ranking_is_shown',
    (tester) async {
      final api = AppTestApi(tester)
        ..givenASmallPhone()
        ..givenARankingOf(players: 3);
      await api.whenThePlayerStartsTheApp();
      await api.whenThePlayerOpensTheLeaderboard();
      api.thenTheRankingInvitesToSignIn(invited: true);
      api.thenNothingOverflows();

      await api.whenThePlayerAnswersTheInvitation();

      api.thenTheAccountScreenIsShown();
    },
  );

  testWidgets('should_not_invite_to_sign_in_when_the_player_is_signed_in', (
    tester,
  ) async {
    final api = AppTestApi(tester)
      ..givenASmallPhone()
      ..givenAKeptSession()
      ..givenARankingOf(players: 3);
    await api.whenThePlayerStartsTheApp();

    await api.whenThePlayerOpensTheLeaderboard();

    api.thenTheRankingInvitesToSignIn(invited: false);
  });

  testWidgets('should_show_the_password_when_the_player_asks_to_see_it', (
    tester,
  ) async {
    final api = AppTestApi(tester)..givenASmallPhone();
    await api.whenThePlayerStartsTheApp();
    await api.whenThePlayerOpensTheAccount();

    await api.whenThePlayerShowsThePassword('a long secret phrase');

    api
      ..thenThePasswordIsReadable()
      ..thenTheRosetteShows('')
      ..thenNothingOverflows();
  });
}
