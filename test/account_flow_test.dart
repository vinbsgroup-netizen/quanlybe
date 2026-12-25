import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quanlybe/admin/admin_state.dart';
import 'package:quanlybe/core/app_state.dart';
import 'package:quanlybe/exercises/exercise.dart';
import 'package:quanlybe/main.dart';
import 'package:quanlybe/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Giả lập phần native của máy bé, chưa liên kết. Chỉ nhận một mã đúng.
class FakeDevice {
  bool linked = false;
  bool ready = false;
  bool activated = false;

  /// Địa chỉ bản mới mà ứng dụng vừa nhờ cài.
  String? installing;

  void install(TestDefaultBinaryMessenger messenger) {
    messenger.setMockMethodCallHandler(const MethodChannel('quanlybe/guard'), (call) async {
      switch (call.method) {
        case 'getStatus':
          return {
            'linked': linked,
            'childName': linked ? 'Bi' : '',
            'active': linked && ready && activated,
            'locked': false,
            'remainingMs': 15 * 60000,
            'sessionMinutes': 15,
            'requiredCount': 3,
            'level': 'grade1',
            'kinds': ['math'],
            'guardSettings': true,
            'permissions': {'usage': true, 'overlay': true},
          };
        case 'link':
          if ((call.arguments as Map)['code'] != 'ABCD-2345') {
            throw PlatformException(code: 'link', message: 'Mã liên kết không đúng.');
          }
          linked = true;
        case 'configure':
          ready = (call.arguments as Map)['ready'] as bool? ?? ready;
        case 'buildNumber':
          return 2;
        case 'installUpdate':
          if (installing != null) {
            throw PlatformException(code: 'update', message: 'Mất mạng.');
          }
          installing = call.arguments as String;
      }
      return null;
    });
  }
}

/// Giả lập máy chủ, trả lời đúng khuôn của `server/routes/api.php`.
class FakeServer {
  Map<String, dynamic>? child;
  final requests = <String>[];

  /// Bản ứng dụng mới nhất đã phát hành.
  Map<String, dynamic>? release;

  /// Giữ lại câu trả lời cho lần tải danh sách tới.
  Completer<void>? holdList;

  late final client = MockClient((request) async {
    final path = request.url.path.replaceFirst('/api/', '');
    if (path == 'release') return _json({'android': release});
    if (path == 'auth-options') return _json({'google': false});
    requests.add('${request.method} $path');
    final body = request.body.isEmpty
        ? const <String, dynamic>{}
        : jsonDecode(request.body) as Map<String, dynamic>;
    switch ('${request.method} $path') {
      case 'POST register' || 'POST login':
        return _json({'token': 'tok', 'email': body['email']});
      case _ when request.headers['Authorization'] != 'Bearer tok':
        return _json({'message': 'Cần đăng nhập.'}, 401);
      case 'GET children':
        final reply = _json({
          'children': [?child],
        });
        await holdList?.future;
        return reply;
      case 'POST children':
        child = {
          'id': 7,
          'name': body['name'],
          'active': false,
          'session_minutes': 15,
          'required_count': 3,
          'level': body['level'],
          'kinds': ['readNumber', 'readText', 'math'],
          'devices': <Map<String, dynamic>>[],
        };
        return _json({'child': child}, 201);
      case 'PATCH children/7':
        child = {...child!, ...body};
        return _json({'child': child});
      case 'POST children/7/code':
        return _json({'code': 'ABCD-2345', 'expires_at': '2026-01-01T00:00:00Z'});
    }
    return _json({'message': 'Không có'}, 404);
  });

  void deviceReports({required List<Map<String, dynamic>> questions}) {
    final now = DateTime.now().toUtc().toIso8601String();
    child = {
      ...child!,
      'devices': [
        {
          'id': 1,
          'name': null,
          'platform': 'android',
          'grants': 0,
          'linked_at': now,
          'seen_at': now,
          'location': null,
          'report': {
            'ready': true,
            'locked': true,
            'remaining_ms': 0,
            'played_ms': 15 * 60000,
            'locks': 1,
            'apps': [
              {'label': 'YouTube', 'ms': 15 * 60000},
            ],
            // PHP viết mảng rỗng thành [], kể cả khi đó là bảng tra theo dạng bài.
            'results': questions.isEmpty
                ? const <Object>[]
                : {
                    'math': [0, 1],
                  },
            'questions': questions,
          },
        },
      ],
    };
  }

  static http.Response _json(Object body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status);
}

void main() {
  late FakeDevice device;
  late FakeServer server;

  setUpAll(() async {
    final loader = FontLoader(readingFont)
      ..addFont(rootBundle.load('assets/fonts/Andika-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Andika-Bold.ttf'));
    await loader.load();
  });

  setUp(() {
    device = FakeDevice();
    server = FakeServer();
  });

  Future<void> start(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(prefs);
    device.install(tester.binding.defaultBinaryMessenger);
    await tester.pumpWidget(QuanLyBeApp(state: await AppState.load(client: server.client)));
    await tester.pumpAndSettle();
  }

  testWidgets('máy của bé chỉ bật giám sát khi bố mẹ kích hoạt', (tester) async {
    await start(tester, prefs: {'setupDone': true});
    await tester.tap(find.text('Đây là máy của bé'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'SAI');
    await tester.tap(find.text('Liên kết'));
    await tester.pumpAndSettle();
    expect(find.text('Mã liên kết không đúng.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'ABCD-2345');
    await tester.tap(find.text('Liên kết'));
    await tester.pumpAndSettle();
    expect(find.text('Chờ bố mẹ kích hoạt'), findsOneWidget);
    expect(device.ready, isTrue, reason: 'đã thiết lập từ trước nên không hỏi PIN lại');

    device.activated = true;
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(find.text('Bé còn 15 phút chơi'), findsOneWidget);
  });

  testWidgets('máy mới liên kết phải đặt PIN trước', (tester) async {
    await start(tester, prefs: {'role': 'child'});
    await tester.enterText(find.byType(TextField), 'ABCD-2345');
    await tester.tap(find.text('Liên kết'));
    await tester.pumpAndSettle();
    expect(find.text('Tạo mã PIN cho bố mẹ'), findsOneWidget);
  });

  testWidgets('bố mẹ tạo tài khoản, thêm bé, kích hoạt và xem câu hỏi', (tester) async {
    await start(tester);
    await tester.tap(find.text('Đây là máy của bố mẹ'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Email'), 'bome@example.com');
    await tester.enterText(find.widgetWithText(TextField, 'Mật khẩu'), 'ngan');
    await tester.tap(find.widgetWithText(FilledButton, 'Tạo tài khoản'));
    await tester.pumpAndSettle();
    expect(find.text('Mật khẩu cần ít nhất 8 ký tự.'), findsOneWidget);
    expect(server.requests, isEmpty);

    await tester.enterText(find.widgetWithText(TextField, 'Mật khẩu'), 'mat-khau-dai');
    await tester.tap(find.widgetWithText(FilledButton, 'Tạo tài khoản'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Thêm bé'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Tên của bé'), 'Bi');
    await tester.tap(find.text('Thêm'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Chưa liên kết máy'), findsOneWidget);

    await tester.tap(find.text('Thêm máy'));
    await tester.pumpAndSettle();
    expect(find.text('ABCD-2345'), findsOneWidget);
    server.deviceReports(questions: const []);
    await tester.tap(find.text('Xong'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Chưa kích hoạt'), findsWidgets);
    expect(find.textContaining('Cho chơi ngay'), findsNothing);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(server.child!['active'], isTrue);
    expect(find.text('Đang khoá, chờ bé làm bài'), findsWidgets);
    expect(find.textContaining('Chưa có câu nào'), findsOneWidget);

    final at = DateTime.now().millisecondsSinceEpoch;
    server.deviceReports(
      questions: [
        {
          'at': at,
          'kind': 'math',
          'text': '5 + 3 = ?',
          'solution': '5 + 3 = 8',
          'given': '9',
          'correct': false,
        },
        {'at': at, 'kind': 'readNumber', 'text': '47', 'solution': 'bốn mươi bảy'},
      ],
    );
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(find.text('Phép tính: 5 + 3 = ?'), findsOneWidget);
    expect(find.text('Đáp án: 5 + 3 = 8\nBé trả lời: 9'), findsOneWidget);
    expect(find.text('Đáp án: bốn mươi bảy\nBé chưa trả lời'), findsOneWidget);
    expect(find.text('YouTube'), findsOneWidget);
    expect(find.text('đúng 0, sai 1'), findsOneWidget);
    // Câu mới nhất đứng trên.
    expect(
      tester.getTopLeft(find.text('Đọc số: 47')).dy,
      lessThan(tester.getTopLeft(find.text('Phép tính: 5 + 3 = ?')).dy),
    );
  });

  testWidgets('hết phiên đăng nhập thì về trang đăng nhập', (tester) async {
    await start(
      tester,
      prefs: {'role': 'admin', 'adminToken': 'cu', 'adminEmail': 'bome@example.com'},
    );
    expect(find.text('Đăng nhập tài khoản quản trị'), findsOneWidget);
    expect(find.text('bome@example.com'), findsOneWidget);
    expect(find.textContaining('Phiên đăng nhập đã hết hạn'), findsOneWidget);
  });

  group('bản mới', () {
    const newer = {'version': '1.2.0', 'build': 3, 'url': 'https://may-chu/quanlybe-1.2.0-3.apk'};
    const signedIn = {'role': 'admin', 'adminToken': 'tok'};

    testWidgets('báo cho bố mẹ và cài khi bấm nút', (tester) async {
      server.release = newer;
      await start(tester, prefs: signedIn);
      expect(find.text('Có bản mới 1.2.0'), findsOneWidget);

      await tester.tap(find.text('Cập nhật'));
      await tester.pumpAndSettle();
      expect(device.installing, newer['url']);

      await tester.tap(find.text('Cập nhật'));
      await tester.pumpAndSettle();
      expect(find.text('Mất mạng.'), findsOneWidget);
      expect(find.text('Cập nhật'), findsOneWidget, reason: 'bấm lại được sau khi lỗi');
    });

    testWidgets('đang dùng bản mới nhất thì không báo', (tester) async {
      server.release = {...newer, 'build': 2};
      await start(tester, prefs: signedIn);
      expect(find.textContaining('Có bản mới'), findsNothing);
    });

    testWidgets('máy của bé chỉ nhắc, nút cập nhật nằm sau mã PIN', (tester) async {
      server.release = newer;
      device.linked = true;
      await start(tester, prefs: {'setupDone': true});
      expect(find.textContaining('Có bản mới'), findsOneWidget);
      expect(find.text('Cập nhật'), findsNothing);
    });

    testWidgets('mở lại ứng dụng thì hỏi lại nếu lần trước không hỏi được', (tester) async {
      server.release = {'build': 'hỏng'};
      await start(tester, prefs: signedIn);
      expect(find.textContaining('Có bản mới'), findsNothing);

      server.release = newer;
      for (final state in ['inactive', 'hidden', 'paused', 'hidden', 'inactive', 'resumed']) {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.values.byName(state));
      }
      await tester.pumpAndSettle();
      expect(find.text('Có bản mới 1.2.0'), findsOneWidget);
    });
  });

  group('AdminState', () {
    Future<AdminState> signedIn(http.Client client) async {
      SharedPreferences.setMockInitialValues({'adminToken': 'tok'});
      return AdminState(await SharedPreferences.getInstance(), client);
    }

    test('mất mạng thì giữ danh sách cũ và báo lý do', () async {
      var online = true;
      final admin = await signedIn(
        MockClient((_) async {
          if (!online) throw http.ClientException('mất mạng');
          return http.Response('{"children":[]}', 200);
        }),
      );
      await admin.refresh();
      online = false;
      await admin.refresh();
      expect(admin.children, isEmpty);
      expect(admin.problem, contains('Không kết nối được máy chủ'));
      expect(admin.signedIn, isTrue);
    });

    test('danh sách tải từ trước không ghi đè thay đổi vừa lưu', () async {
      final admin = await signedIn(server.client);
      await admin.addChild('Bi', Level.grade1);
      server.holdList = Completer();
      final loading = admin.refresh();
      await Future<void>.delayed(Duration.zero);
      await admin.update(7, active: true);
      server.holdList!.complete();
      await loading;
      expect(admin.find(7)!.active, isTrue);
    });
  });
}
