import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

import '../support/openapi_contract_mother.dart';
import '../support/openapi_contract_test_api.dart';

/// Shared OpenAPI 3.1 contract tests for the Layer-3 HTTP gateways (C-26,
/// decision P-3). Every outbound request body and parameter is validated with
/// JSON Schema 2020-12 directly against `test/contract/openapi.yaml`, and every
/// gateway decodes the verbatim response examples from the same contract file.
void main() {
  group('OpenAPI 3.1 shared schema contract — HttpAccountGateway', () {
    test('should_match_register_request_schema_and_parse_registered_example_when_registering_player', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/auth/register',
        method: 'post',
        statusCode: '201',
        exampleName: 'registered',
      );

      await api.whenRegistering(
        OpenApiContractMother.registrationCredentials(),
      );

      api.thenOutboundRequestMatchesContract(
        path: '/auth/register',
        method: 'post',
      );
      api.thenSessionWasParsed(
        userId: '550e8400-e29b-41d4-a716-446655440000',
        username: 'hexa_master',
        expectedLifetime: const Duration(seconds: 604800),
      );
    });

    test(
      'should_map_validation_error_contract_example_when_register_returns_400',
      () async {
        final api = OpenApiContractTestApi.create()
            .givenContractResponseExample(
              path: '/auth/register',
              method: 'post',
              statusCode: '400',
              exampleName: 'shortPassword',
            );

        await api.whenRegistering(
          OpenApiContractMother.registrationCredentials(),
        );

        api.thenOutboundRequestMatchesContract(
          path: '/auth/register',
          method: 'post',
        );
        api.thenRemoteErrorWasThrown(
          kind: RemoteErrorKind.validation,
          code: 'VALIDATION_ERROR',
        );
      },
    );

    test(
      'should_map_email_taken_contract_example_when_register_returns_409',
      () async {
        final api = OpenApiContractTestApi.create()
            .givenContractResponseExample(
              path: '/auth/register',
              method: 'post',
              statusCode: '409',
              exampleName: 'emailTaken',
            );

        await api.whenRegistering(
          OpenApiContractMother.registrationCredentials(),
        );

        api.thenOutboundRequestMatchesContract(
          path: '/auth/register',
          method: 'post',
        );
        api.thenRemoteErrorWasThrown(
          kind: RemoteErrorKind.emailTaken,
          code: 'EMAIL_TAKEN',
        );
      },
    );

    test(
      'should_map_username_taken_contract_example_when_register_returns_409',
      () async {
        final api = OpenApiContractTestApi.create()
            .givenContractResponseExample(
              path: '/auth/register',
              method: 'post',
              statusCode: '409',
              exampleName: 'usernameTaken',
            );

        await api.whenRegistering(
          OpenApiContractMother.registrationCredentials(),
        );

        api.thenOutboundRequestMatchesContract(
          path: '/auth/register',
          method: 'post',
        );
        api.thenRemoteErrorWasThrown(
          kind: RemoteErrorKind.usernameTaken,
          code: 'USERNAME_TAKEN',
        );
      },
    );

    test('should_match_login_request_schema_and_parse_signed_in_example_when_signing_in', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/auth/login',
        method: 'post',
        statusCode: '200',
        exampleName: 'signedIn',
      );

      await api.whenSigningIn(OpenApiContractMother.signInCredentials());

      api.thenOutboundRequestMatchesContract(
        path: '/auth/login',
        method: 'post',
      );
      api.thenSessionWasParsed(
        userId: '550e8400-e29b-41d4-a716-446655440000',
        username: 'hexa_master',
        expectedLifetime: const Duration(seconds: 604800),
      );
    });

    test(
      'should_map_invalid_credentials_contract_example_when_login_returns_401',
      () async {
        final api = OpenApiContractTestApi.create()
            .givenContractResponseExample(
              path: '/auth/login',
              method: 'post',
              statusCode: '401',
              exampleName: 'invalidCredentials',
            );

        await api.whenSigningIn(OpenApiContractMother.signInCredentials());

        api.thenOutboundRequestMatchesContract(
          path: '/auth/login',
          method: 'post',
        );
        api.thenRemoteErrorWasThrown(
          kind: RemoteErrorKind.invalidCredentials,
          code: 'INVALID_CREDENTIALS',
        );
      },
    );

    test(
      'should_map_too_many_requests_contract_example_when_register_returns_429',
      () async {
        final api = OpenApiContractTestApi.create()
            .givenContractResponseExample(
              path: '/auth/register',
              method: 'post',
              statusCode: '429',
              exampleName: 'tooManyRequests',
            );

        await api.whenRegistering(
          OpenApiContractMother.registrationCredentials(),
        );

        api.thenOutboundRequestMatchesContract(
          path: '/auth/register',
          method: 'post',
        );
        api.thenRemoteErrorWasThrown(
          kind: RemoteErrorKind.server,
          code: 'TOO_MANY_REQUESTS',
        );
      },
    );

    test(
      'should_map_too_many_requests_contract_example_when_login_returns_429',
      () async {
        final api = OpenApiContractTestApi.create()
            .givenContractResponseExample(
              path: '/auth/login',
              method: 'post',
              statusCode: '429',
              exampleName: 'tooManyRequests',
            );

        await api.whenSigningIn(OpenApiContractMother.signInCredentials());

        api.thenOutboundRequestMatchesContract(
          path: '/auth/login',
          method: 'post',
        );
        api.thenRemoteErrorWasThrown(
          kind: RemoteErrorKind.server,
          code: 'TOO_MANY_REQUESTS',
        );
      },
    );
    test(
      'should_map_payload_too_large_contract_example_when_register_returns_413',
      () async {
        final api = OpenApiContractTestApi.create()
            .givenContractResponseExample(
              path: '/auth/register',
              method: 'post',
              statusCode: '413',
              exampleName: 'payloadTooLarge',
            );

        await api.whenRegistering(
          OpenApiContractMother.registrationCredentials(),
        );

        api.thenOutboundRequestMatchesContract(
          path: '/auth/register',
          method: 'post',
        );
        api.thenRemoteErrorWasThrown(
          kind: RemoteErrorKind.server,
          code: 'PAYLOAD_TOO_LARGE',
        );
      },
    );

    test(
      'should_map_payload_too_large_contract_example_when_login_returns_413',
      () async {
        final api = OpenApiContractTestApi.create()
            .givenContractResponseExample(
              path: '/auth/login',
              method: 'post',
              statusCode: '413',
              exampleName: 'payloadTooLarge',
            );

        await api.whenSigningIn(OpenApiContractMother.signInCredentials());

        api.thenOutboundRequestMatchesContract(
          path: '/auth/login',
          method: 'post',
        );
        api.thenRemoteErrorWasThrown(
          kind: RemoteErrorKind.server,
          code: 'PAYLOAD_TOO_LARGE',
        );
      },
    );
  });

  group('OpenAPI 3.1 shared schema contract — HttpProgressGateway', () {
    test('should_match_sync_request_schema_and_parse_endless_merged_example_when_syncing_hexa_lines', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/progress/sync',
        method: 'put',
        statusCode: '200',
        exampleName: 'endlessMerged',
      );

      await api.whenSyncingProgress(
        'hexa-lines',
        OpenApiContractMother.endlessProgress(),
        OpenApiContractMother.activeSession(),
      );

      api.thenOutboundRequestMatchesContract(
        path: '/progress/sync',
        method: 'put',
      );
      api.thenSyncSucceededWithRecords(
        count: 1,
        firstGameId: 'hexa-lines',
        firstLevelId: '',
        firstStats: const {'score': 5100},
      );
    });

    test('should_match_sync_request_schema_when_pulling_hexa_merge_without_local_records', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/progress/sync',
        method: 'put',
        statusCode: '200',
        exampleName: 'endlessMerged',
      );

      await api.whenSyncingProgress(
        'hexa-merge',
        const [],
        OpenApiContractMother.activeSession(),
      );

      api.thenOutboundRequestMatchesContract(
        path: '/progress/sync',
        method: 'put',
      );
      api.thenSyncSucceededWithRecords(count: 1);
    });

    test('should_match_sync_request_schema_and_parse_fit_merged_example_when_syncing_hexa_fit', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/progress/sync',
        method: 'put',
        statusCode: '200',
        exampleName: 'hexaFitMerged',
      );

      await api.whenSyncingProgress(
        'hexa-fit',
        OpenApiContractMother.fitProgress(),
        OpenApiContractMother.activeSession(),
      );

      api.thenOutboundRequestMatchesContract(
        path: '/progress/sync',
        method: 'put',
      );
      api.thenSyncSucceededWithRecords(
        count: 2,
        firstGameId: 'hexa-fit',
        firstLevelId: 'hexa-fit-001',
        firstStats: const {'stars': 3, 'moves': 4, 'seconds': 22},
      );
    });

    test('should_match_sync_request_schema_and_parse_sort_merged_example_when_syncing_hexa_sort', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/progress/sync',
        method: 'put',
        statusCode: '200',
        exampleName: 'hexaSortMerged',
      );

      await api.whenSyncingProgress(
        'hexa-sort',
        OpenApiContractMother.sortProgress(),
        OpenApiContractMother.activeSession(),
      );

      api.thenOutboundRequestMatchesContract(
        path: '/progress/sync',
        method: 'put',
      );
      api.thenSyncSucceededWithRecords(
        count: 1,
        firstGameId: 'hexa-sort',
        firstLevelId: 'hexa-sort-001',
        firstStats: const {'stars': 3, 'moves': 10, 'score': 130},
      );
    });

    test('should_map_future_timestamp_contract_example_when_progress_sync_returns_400', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/progress/sync',
        method: 'put',
        statusCode: '400',
        exampleName: 'futureTimestamp',
      );

      await api.whenSyncingProgress(
        'hexa-lines',
        OpenApiContractMother.endlessProgress(),
        OpenApiContractMother.activeSession(),
      );

      api.thenOutboundRequestMatchesContract(
        path: '/progress/sync',
        method: 'put',
      );
      api.thenRemoteErrorWasThrown(
        kind: RemoteErrorKind.validation,
        code: 'VALIDATION_ERROR',
      );
    });

    test('should_map_level_not_found_contract_example_when_progress_sync_returns_404', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/progress/sync',
        method: 'put',
        statusCode: '404',
        exampleName: 'levelNotFound',
      );

      await api.whenSyncingProgress(
        'hexa-fit',
        OpenApiContractMother.fitProgress(),
        OpenApiContractMother.activeSession(),
      );

      api.thenOutboundRequestMatchesContract(
        path: '/progress/sync',
        method: 'put',
      );
      api.thenRemoteErrorWasThrown(
        kind: RemoteErrorKind.notFound,
        code: 'LEVEL_NOT_FOUND',
      );
    });
    test('should_map_payload_too_large_contract_example_when_progress_sync_returns_413', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/progress/sync',
        method: 'put',
        statusCode: '413',
        exampleName: 'payloadTooLarge',
      );

      await api.whenSyncingProgress(
        'hexa-fit',
        OpenApiContractMother.fitProgress(),
        OpenApiContractMother.activeSession(),
      );

      api.thenOutboundRequestMatchesContract(
        path: '/progress/sync',
        method: 'put',
      );
      api.thenRemoteErrorWasThrown(
        kind: RemoteErrorKind.server,
        code: 'PAYLOAD_TOO_LARGE',
      );
    });

    test('should_map_service_unavailable_contract_example_when_progress_sync_returns_503', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/progress/sync',
        method: 'put',
        statusCode: '503',
        exampleName: 'serviceUnavailable',
      );

      await api.whenSyncingProgress(
        'hexa-fit',
        OpenApiContractMother.fitProgress(),
        OpenApiContractMother.activeSession(),
      );

      api.thenOutboundRequestMatchesContract(
        path: '/progress/sync',
        method: 'put',
      );
      api.thenRemoteErrorWasThrown(
        kind: RemoteErrorKind.server,
        code: 'SERVICE_UNAVAILABLE',
      );
    });
  });

  group('OpenAPI 3.1 shared schema contract — HttpLeaderboardGateway', () {
    test('should_match_global_leaderboard_parameters_and_parse_endless_example_when_fetching_hexa_lines', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/leaderboards/{gameId}',
        method: 'get',
        statusCode: '200',
        exampleName: 'endlessLeaderboard',
      );

      await api.whenFetchingLeaderboard('hexa-lines');

      api.thenOutboundRequestMatchesContract(
        path: '/leaderboards/{gameId}',
        method: 'get',
      );
      api.thenLeaderboardWasParsed(
        entryCount: 2,
        topUsername: 'hexa_master',
        topScore: 12480,
      );
    });

    test('should_match_global_leaderboard_parameters_and_parse_fit_example_when_fetching_hexa_fit', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/leaderboards/{gameId}',
        method: 'get',
        statusCode: '200',
        exampleName: 'hexaFitLeaderboard',
      );

      await api.whenFetchingLeaderboard('hexa-fit');

      api.thenOutboundRequestMatchesContract(
        path: '/leaderboards/{gameId}',
        method: 'get',
      );
      api.thenLeaderboardWasParsed(
        entryCount: 1,
        topUsername: 'hexa_master',
        topLevelsCompleted: 15,
        topStars: 45,
        topMoves: 150,
        topSeconds: 412,
      );
    });

    test('should_match_global_leaderboard_parameters_and_parse_sort_example_when_fetching_hexa_sort', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/leaderboards/{gameId}',
        method: 'get',
        statusCode: '200',
        exampleName: 'hexaSortLeaderboard',
      );

      await api.whenFetchingLeaderboard('hexa-sort');

      api.thenOutboundRequestMatchesContract(
        path: '/leaderboards/{gameId}',
        method: 'get',
      );
      api.thenLeaderboardWasParsed(
        entryCount: 1,
        topUsername: 'hexa_master',
        topLevelsCompleted: 10,
        topStars: 28,
        topMoves: 112,
        topScore: 1450,
      );
    });

    test('should_match_level_leaderboard_parameters_and_parse_fit_example_when_fetching_hexa_fit_level', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/leaderboards/{gameId}/levels/{levelId}',
        method: 'get',
        statusCode: '200',
        exampleName: 'hexaFitLevel',
      );

      await api.whenFetchingLeaderboard('hexa-fit', levelId: 'hexa-fit-001');

      api.thenOutboundRequestMatchesContract(
        path: '/leaderboards/{gameId}/levels/{levelId}',
        method: 'get',
      );
      api.thenLeaderboardWasParsed(
        entryCount: 2,
        topUsername: 'puzzle_pro',
        topStars: 3,
        topMoves: 4,
        topSeconds: 18,
      );
    });

    test('should_match_level_leaderboard_parameters_and_parse_sort_example_when_fetching_hexa_sort_level', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/leaderboards/{gameId}/levels/{levelId}',
        method: 'get',
        statusCode: '200',
        exampleName: 'hexaSortLevel',
      );

      await api.whenFetchingLeaderboard('hexa-sort', levelId: 'hexa-sort-001');

      api.thenOutboundRequestMatchesContract(
        path: '/leaderboards/{gameId}/levels/{levelId}',
        method: 'get',
      );
      api.thenLeaderboardWasParsed(
        entryCount: 1,
        topUsername: 'hexa_master',
        topStars: 3,
        topMoves: 10,
        topScore: 130,
      );
    });

    test('should_map_game_has_no_levels_contract_example_when_level_leaderboard_returns_400', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/leaderboards/{gameId}/levels/{levelId}',
        method: 'get',
        statusCode: '400',
        exampleName: 'gameHasNoLevels',
      );

      await api.whenFetchingLeaderboard('hexa-lines', levelId: 'hexa-fit-001');

      api.thenOutboundRequestMatchesContract(
        path: '/leaderboards/{gameId}/levels/{levelId}',
        method: 'get',
      );
      api.thenRemoteErrorWasThrown(
        kind: RemoteErrorKind.validation,
        code: 'GAME_HAS_NO_LEVELS',
      );
    });
    test('should_map_service_unavailable_contract_example_when_global_leaderboard_returns_503', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/leaderboards/{gameId}',
        method: 'get',
        statusCode: '503',
        exampleName: 'serviceUnavailable',
      );

      await api.whenFetchingLeaderboard('hexa-lines');

      api.thenOutboundRequestMatchesContract(
        path: '/leaderboards/{gameId}',
        method: 'get',
      );
      api.thenRemoteErrorWasThrown(
        kind: RemoteErrorKind.server,
        code: 'SERVICE_UNAVAILABLE',
      );
    });

    test('should_map_service_unavailable_contract_example_when_level_leaderboard_returns_503', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/leaderboards/{gameId}/levels/{levelId}',
        method: 'get',
        statusCode: '503',
        exampleName: 'serviceUnavailable',
      );

      await api.whenFetchingLeaderboard('hexa-fit', levelId: 'hexa-fit-001');

      api.thenOutboundRequestMatchesContract(
        path: '/leaderboards/{gameId}/levels/{levelId}',
        method: 'get',
      );
      api.thenRemoteErrorWasThrown(
        kind: RemoteErrorKind.server,
        code: 'SERVICE_UNAVAILABLE',
      );
    });
  });

  group('OpenAPI 3.1 shared schema contract — HttpLevelGateway', () {
    test('should_match_list_levels_parameters_and_parse_hexa_fit_levels_example_when_fetching_levels', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/levels',
        method: 'get',
        statusCode: '200',
        exampleName: 'hexaFitLevels',
      );

      await api.whenFetchingLevels(
        cursor: OpenApiContractMother.levelSyncCursor(),
      );

      api.thenOutboundRequestMatchesContract(path: '/levels', method: 'get');
      api.thenLevelPageWasParsed(
        levelCount: 1,
        firstLevelId: 'hexa-fit-001',
        firstVersion: 2,
        syncedAt: DateTime.utc(2026, 11, 28, 18),
      );
    });

    test('should_map_invalid_timestamp_contract_example_when_list_levels_returns_400', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/levels',
        method: 'get',
        statusCode: '400',
        exampleName: 'invalidTimestamp',
      );

      await api.whenFetchingLevels(
        cursor: OpenApiContractMother.levelSyncCursor(),
      );

      api.thenOutboundRequestMatchesContract(path: '/levels', method: 'get');
      api.thenRemoteErrorWasThrown(
        kind: RemoteErrorKind.validation,
        code: 'VALIDATION_ERROR',
      );
    });
    test('should_map_service_unavailable_contract_example_when_list_levels_returns_503', () async {
      final api = OpenApiContractTestApi.create().givenContractResponseExample(
        path: '/levels',
        method: 'get',
        statusCode: '503',
        exampleName: 'serviceUnavailable',
      );

      await api.whenFetchingLevels(
        cursor: OpenApiContractMother.levelSyncCursor(),
      );

      api.thenOutboundRequestMatchesContract(path: '/levels', method: 'get');
      api.thenRemoteErrorWasThrown(
        kind: RemoteErrorKind.server,
        code: 'SERVICE_UNAVAILABLE',
      );
    });
  });

  group('OpenAPI 3.1 JSON Schema 2020-12 validator strictness', () {
    test('should_reject_disallowed_property_when_validated_against_register_request_schema', () {
      final api = OpenApiContractTestApi.create();

      api.whenValidatingPayloadAgainstRequestBody(
        path: '/auth/register',
        method: 'post',
        payload: const {
          'email': 'player@example.com',
          'username': 'hexa_master',
          'password': 'correct horse battery staple',
          'role': 'ADMIN',
        },
      );

      api.thenSchemaRejectedPayload();
    });
  });
}
