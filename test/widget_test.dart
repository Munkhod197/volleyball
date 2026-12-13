import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:volleyball_app/athletic_theme.dart';
import 'package:volleyball_app/club_api.dart';
import 'package:volleyball_app/club_details.dart';
import 'package:volleyball_app/club_program.dart';
import 'package:volleyball_app/club_splash.dart';
import 'package:volleyball_app/main.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  test('Windows debug uses the local Laravel API without a Dart define', () {
    final previous = debugDefaultTargetPlatformOverride;
    addTearDown(() => debugDefaultTargetPlatformOverride = previous);
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(ClubApi().configured, isTrue);
  });

  testWidgets('Splash waits for session restoration before showing login', (
    tester,
  ) async {
    final api = _GuestApi();
    final restore = Completer<Map<String, dynamic>?>();
    api.pendingRestore = restore.future;
    await tester.pumpWidget(MyApp(api: api));
    expect(find.byType(ClubSplash), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(ClubSplash), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    restore.complete(null);
    await tester.pumpAndSettle();
    expect(find.byType(ClubSplash), findsNothing);
    expect(find.text('Эхлэх'), findsOneWidget);
  });

  testWidgets('An already used callback falls back to the saved session', (
    tester,
  ) async {
    await tester.pumpWidget(
      MyApp(api: _UsedCallbackApi(), webLoginCode: 'used-code'),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Тамирчин А'), findsWidgets);
    expect(find.text('Нэвтрэх'), findsNothing);
  });

  testWidgets('Session dialog updates booking and the available seat count', (
    tester,
  ) async {
    final changes = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showSessionDetails(
                context,
                {
                  'location': 'Төв заал',
                  'registration': {
                    'capacity': 6,
                    'available': 2,
                    'open': true,
                    'registered': false,
                  },
                },
                changeRegistration: (register) async {
                  changes.add(register);
                  return {
                    'capacity': 6,
                    'available': register ? 1 : 2,
                    'open': true,
                    'registered': register,
                  };
                },
              ),
              child: const Text('Бэлтгэл нээх'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Бэлтгэл нээх'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 6'), findsOneWidget);
    await tester.tap(find.text('Бэлтгэлд бүртгүүлэх'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 6'), findsOneWidget);
    expect(find.text('Бүртгэлтэй'), findsOneWidget);
    await tester.tap(find.text('Бүртгэл цуцлах'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 6'), findsOneWidget);
    expect(changes, [true, false]);
  });

  testWidgets('Player can apply to an open group on a 320px phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = _PlayerApi();
    await tester.pumpWidget(MyApp(api: api));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Бүлэгт элсэх').hitTestable(),
      160,
    );
    await tester.tap(find.text('Бүлэгт элсэх').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('U16'), findsOneWidget);
    await tester.tap(find.text('Элсэх хүсэлт илгээх'));
    await tester.pumpAndSettle();

    expect(find.text('Хүсэлт илгээсэн'), findsOneWidget);
    expect(find.text('Элсэх хүсэлт илгээх'), findsNothing);
    expect(api.requests, [
      'GET /dashboard',
      'GET /group-enrollments',
      'PUT /group-enrollments/4',
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Progress chart changes skill without fabricating empty months', (
    tester,
  ) async {
    final months = [
      {
        'month': '2026-10',
        'serve': 3,
        'attack': 2,
        'reception': 3,
        'block': 4,
        'setting': 4,
        'teamwork': 5,
      },
      {
        'month': '2026-12',
        'serve': 5,
        'attack': 4,
        'reception': 4,
        'block': 4,
        'setting': 5,
        'teamwork': 5,
      },
    ];
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(body: PlayerProgressChart(months: months)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2026-10 – 2026-12 · 1–5'), findsOneWidget);
    await tester.tap(find.text('Сервис'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Довтолгоо').last);
    await tester.pumpAndSettle();
    expect(find.text('Довтолгоо'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Primary navigation fits the requested viewport sizes', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = _PlayerApi();
    for (final brightness in Brightness.values) {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      for (final size in const [
        Size(320, 568),
        Size(360, 800),
        Size(375, 812),
        Size(390, 844),
        Size(430, 932),
        Size(768, 1024),
        Size(1280, 720),
        Size(568, 320),
        Size(844, 390),
        Size(1024, 768),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(MyApp(api: api));
        await tester.pumpAndSettle();
        for (final label in [
          'Нүүр',
          'Хуваарь',
          'Клуб',
          'Мэдэгдэл',
          'Профайл',
        ]) {
          expect(find.text(label), findsWidgets, reason: '$size $brightness');
        }
        expect(tester.takeException(), isNull, reason: '$size $brightness');
      }
    }
  });

  testWidgets('Reminder preferences save from the notifications tab', (
    tester,
  ) async {
    final api = _PlayerApi();
    await tester.pumpWidget(MyApp(api: api));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Мэдэгдэл').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сануулгын тохиргоо'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Төлбөрийн сануулга'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Хадгалах'));
    await tester.pumpAndSettle();
    expect(api.reminderPreferences, {
      'training_reminders': true,
      'payment_reminders': false,
    });
    expect(find.text('Сануулгын тохиргоог хадгаллаа.'), findsOneWidget);
  });

  testWidgets('Reduced motion skips the startup animation', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: ClubHome(api: _GuestApi()),
      ),
    );
    await tester.pump();
    expect(find.byType(ClubSplash), findsNothing);
    expect(find.text('Эхлэх'), findsOneWidget);
  });

  testWidgets('Desktop login puts the form beside the cover', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MyApp(api: ClubApi()));
    await tester.pumpAndSettle();

    expect(find.text('UB Volleyball Club'), findsOneWidget);
    expect(find.text('И-мэйл'), findsOneWidget);
    expect(find.text('Нэвтрэх'), findsOneWidget);
    expect(
      tester.getRect(find.byType(CourtBackdrop)).right,
      lessThan(tester.getRect(find.byType(TextField).first).left),
    );
    expect(find.text('Багш нар').hitTestable(), findsOneWidget);
  });

  testWidgets('Parent can edit their name and open linked player attendance', (
    tester,
  ) async {
    final api = _ParentApi();
    await tester.pumpWidget(MyApp(api: api));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Профайл засах'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    await tester.enterText(find.byType(TextFormField).first, 'Шинэ нэр');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Хадгалах'));
    await tester.pumpAndSettle();
    expect(find.text('Сайн байна уу, Шинэ нэр'), findsOneWidget);

    await tester.tap(find.text('Холбоотой тамирчид'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Тамирчин А'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ирцийн түүх'));
    await tester.pumpAndSettle();
    expect(find.text('Тамирчин А · Ирцийн түүх'), findsOneWidget);
    expect(find.text('Ирсэн'), findsOneWidget);
    expect(api.requests, [
      'PATCH /profile',
      'GET /parent/players',
      'GET /parent/players/7/attendance',
    ]);
  });

  testWidgets('Player sees live overview and opens the schedule from it', (
    tester,
  ) async {
    final api = _PlayerApi();
    await tester.pumpWidget(MyApp(api: api));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Хуваарь харах').hitTestable(),
      140,
    );
    expect(find.text('Дараагийн бэлтгэл'), findsOneWidget);
    expect(find.text('Төв заал'), findsOneWidget);
    await tester.tap(find.text('Хуваарь харах'));
    await tester.pumpAndSettle();
    expect(find.text('Дараагийн бэлтгэл'), findsNothing);
    expect(find.text('Төв заал'), findsOneWidget);
    expect(api.requests, ['GET /dashboard', 'GET /training-sessions']);

    await tester.tap(find.byTooltip('Нүүр хуудас'));
    await tester.pumpAndSettle();
    expect(find.text('Дараагийн бэлтгэл'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('QR бүртгэл').hitTestable(), 160);
    await tester.tap(find.text('QR бүртгэл').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('QR уншуулах'), findsOneWidget);
    await tester.tap(find.text('Код оруулах'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Ирц бүртгүүлэх'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Дасгалжуулагчийн өгсөн бүтэн кодыг оруулна уу.'),
      findsOneWidget,
    );
    expect(api.requests, ['GET /dashboard', 'GET /training-sessions']);
  });

  testWidgets('Player sees the status returned after QR check-in', (
    tester,
  ) async {
    final api = _PlayerApi();
    await tester.pumpWidget(MyApp(api: api));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('QR бүртгэл').hitTestable(), 160);
    await tester.tap(find.text('QR бүртгэл').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Код оруулах'));
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    final token = List.filled(64, 'a').join();
    await tester.enterText(
      find.descendant(of: dialog, matching: find.byType(TextField)),
      token,
    );
    await tester.tap(
      find.descendant(of: dialog, matching: find.text('Ирц бүртгүүлэх')),
    );
    await tester.pumpAndSettle();

    expect(api.requests, contains('POST /attendance/check-in'));
    expect(api.checkInData, {'token': token});
    expect(find.text('Сүүлийн QR бүртгэл'), findsOneWidget);
    expect(find.text('Хоцорсон'), findsOneWidget);
  });

  testWidgets(
    'Desktop navigation restores the profile after viewing a detail',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final api = _PlayerApi();
      await tester.pumpWidget(MyApp(api: api));
      await tester.pumpAndSettle();

      final nav = find.byType(AthleticNav);
      expect(tester.widget<AthleticNav>(nav).rail, isTrue);
      await tester.tap(
        find.descendant(of: nav, matching: find.text('Профайл')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ирцийн түүх'));
      await tester.pumpAndSettle();
      expect(find.text('Ирсэн'), findsOneWidget);
      expect(find.text('Тасалсан'), findsOneWidget);
      expect(tester.widget<AthleticNav>(nav).index, 4);
      await tester.tap(find.byTooltip('Буцах'));
      await tester.pumpAndSettle();
      expect(find.text('Миний бүртгэл'), findsOneWidget);
      expect(api.requests, ['GET /dashboard', 'GET /attendance']);
    },
  );

  testWidgets('Welcome and registration fit a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 620);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MyApp(api: ClubApi()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Шинээр бүртгүүлэх').hitTestable(),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Шинээр бүртгүүлэх'));
    await tester.pumpAndSettle();
    expect(find.text('Бүртгэлийн төрөл'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Onboarding opens login on a narrow configured phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 620);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MyApp(api: _GuestApi()));
    await tester.pumpAndSettle();

    expect(find.text('Волейболын шинэ түвшинд тавтай морил.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    final start = find.text('Эхлэх');
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(find.text('Нэвтрэх'), findsOneWidget);
    expect(find.text('И-мэйл'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Coach saves a roster status on the selected player', (
    tester,
  ) async {
    final api = _CoachApi();
    await tester.pumpWidget(MyApp(api: api));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Хуваарь'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Дасгалын заал'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Тамирчин А'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Чөлөөтэй'));
    await tester.pumpAndSettle();
    expect(find.text('Чөлөөтэй'), findsOneWidget);
    expect(api.saved, {'status': 'excused'});
  });

  testWidgets('Invoice displays an unavailable payment provider clearly', (
    tester,
  ) async {
    await tester.pumpWidget(MyApp(api: _PlayerApi()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Төлөх нэхэмжлэх · 3').hitTestable(),
      140,
    );
    await tester.tap(find.text('Төлөх нэхэмжлэх · 3'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Нэхэмжлэл №5'));
    await tester.pumpAndSettle();
    expect(find.text('QPay төлбөр одоогоор идэвхгүй байна.'), findsOneWidget);
    expect(find.text('QPay QR авах'), findsNothing);
  });
}

class _GuestApi extends ClubApi {
  _GuestApi()
    : super(
        transport: Dio(BaseOptions(baseUrl: 'https://club.example/api/v1')),
      );

  Future<Map<String, dynamic>?>? pendingRestore;

  @override
  Future<Map<String, dynamic>?> restore(CancelToken cancel) async =>
      pendingRestore == null ? null : await pendingRestore;
}

class _PlayerApi extends ClubApi {
  final requests = <String>[];
  Object? checkInData;
  Object? reminderPreferences;
  static const session = {
    'id': 21,
    'location': 'Төв заал',
    'starts_at': '2026-12-06 09:00:00',
  };

  @override
  Future<Map<String, dynamic>> restore(CancelToken cancel) async => {
    'id': 1,
    'name': 'Тамирчин А',
    'email': 'player@example.test',
    'role': 'player',
  };

  @override
  Future<dynamic> request(
    String method,
    String path,
    CancelToken cancel, {
    Object? data,
    int? page,
  }) async {
    requests.add('$method $path');
    if (path == '/attendance/check-in') {
      checkInData = data;
      return {...session, 'status': 'late'};
    }
    return switch (path) {
      '/dashboard' => {
        'next_session': session,
        'active_memberships': 2,
        'outstanding_invoices': 3,
      },
      '/notifications' => {
        'data': <Map<String, dynamic>>[],
        'current_page': 1,
        'last_page': 1,
        'unread_count': 0,
      },
      '/notification-preferences' =>
        method == 'PUT'
            ? reminderPreferences = data
            : {'training_reminders': true, 'payment_reminders': true},
      '/group-enrollments' => {
        'data': [
          {'id': 4, 'name': 'U16', 'accepts_join_requests': true},
        ],
        'current_page': 1,
        'last_page': 1,
      },
      '/group-enrollments/4' => {'status': 'pending'},
      '/training-sessions' => {
        'data': [session],
        'current_page': 1,
        'last_page': 1,
      },
      '/attendance' => {
        'data': [
          {'id': 1, 'status': 'present'},
          {'id': 2, 'status': 'absent'},
        ],
        'current_page': 1,
        'last_page': 1,
      },
      '/invoices' => {
        'data': [
          {'id': 5, 'status': 'open', 'amount_minor': 2500000},
        ],
        'current_page': 1,
        'last_page': 1,
      },
      '/payments/5/status' => {
        'id': 5,
        'status': 'open',
        'amount_minor': 2500000,
        'qpay_available': false,
      },
      _ => throw StateError('Unexpected request $path'),
    };
  }
}

class _UsedCallbackApi extends _PlayerApi {
  @override
  Future<Map<String, dynamic>> redeemWebLogin(
    String code,
    CancelToken cancel,
  ) async {
    final request = RequestOptions(path: '/auth/web-login');
    throw DioException.badResponse(
      statusCode: 422,
      requestOptions: request,
      response: Response<void>(requestOptions: request, statusCode: 422),
    );
  }
}

class _CoachApi extends ClubApi {
  Object? saved;

  @override
  Future<Map<String, dynamic>> restore(CancelToken cancel) async => {
    'id': 3,
    'name': 'Дасгалжуулагч А',
    'email': 'coach@example.test',
    'role': 'coach',
  };

  @override
  Future<dynamic> request(
    String method,
    String path,
    CancelToken cancel, {
    Object? data,
    int? page,
  }) async {
    if (method == 'PUT' && path == '/coach/sessions/21/attendance/7') {
      saved = data;
      return {'id': 8, 'status': 'excused'};
    }
    final records = switch (path) {
      '/coach/sessions' => [
        {
          'id': 21,
          'location': 'Дасгалын заал',
          'starts_at': '2026-12-06 09:00:00',
        },
      ],
      '/coach/sessions/21/attendance' => [
        {'player_id': 7, 'name': 'Тамирчин А', 'attendance_id': null},
      ],
      _ => throw StateError('Unexpected request $path'),
    };
    return {'data': records, 'current_page': 1, 'last_page': 1};
  }
}

class _ParentApi extends ClubApi {
  final requests = <String>[];
  final account = <String, dynamic>{
    'id': 4,
    'name': 'Анхны нэр',
    'email': 'parent@example.test',
    'role': 'parent',
  };

  @override
  Future<Map<String, dynamic>> restore(CancelToken cancel) async => account;

  @override
  Future<dynamic> request(
    String method,
    String path,
    CancelToken cancel, {
    Object? data,
    int? page,
  }) async {
    requests.add('$method $path');
    if (path == '/profile') {
      return {...account, ...(data as Map<String, dynamic>)};
    }

    final records = switch (path) {
      '/parent/players' => [
        {'id': 7, 'name': 'Тамирчин А'},
      ],
      '/parent/players/7/attendance' => [
        {'id': 1, 'status': 'present', 'checked_in_at': '2026-12-01 10:00:00'},
      ],
      _ => throw StateError('Unexpected request $path'),
    };
    return {'data': records, 'current_page': 1, 'last_page': 1};
  }
}
