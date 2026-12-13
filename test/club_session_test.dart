import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:volleyball_app/club_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Welcome stays dismissed after reopening the app and signing out',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final first = ClubApi();
      expect(await first.hasSeenWelcome(), isFalse);
      await first.markWelcomeSeen();
      final reopened = ClubApi();
      expect(await reopened.hasSeenWelcome(), isTrue);
      await reopened.clear();
      expect(await ClubApi().hasSeenWelcome(), isTrue);
    },
  );

  test('Sign-in survives a fresh API instance until logout', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final cancel = CancelToken();
    final client = Dio(BaseOptions(baseUrl: 'https://club.example/api/v1'));
    const account = {'name': 'Тамирчин', 'role': 'player'};
    const accessToken = 'test-token';
    var checks = 0;
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.path == '/auth/me') {
            expect(options.headers['Authorization'], 'Bearer $accessToken');
            checks++;
          }
          handler.resolve(
            Response(
              requestOptions: options,
              data: {
                'data': options.path == '/auth/login'
                    ? {'token': accessToken, 'user': account}
                    : account,
              },
            ),
          );
        },
      ),
    );
    final first = ClubApi(transport: client);
    await first.authenticate({}, cancel, register: false);
    final reopened = ClubApi(transport: client);
    expect(await reopened.restore(cancel), account);
    await reopened.clear();
    expect(await ClubApi(transport: client).restore(cancel), isNull);
    expect(checks, 1);
  });
}
