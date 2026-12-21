import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quanlybe/core/app_state.dart';
import 'package:quanlybe/features/parent_page.dart';
import 'package:quanlybe/features/permissions_list.dart';
import 'package:quanlybe/main.dart';
import 'package:quanlybe/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Ảnh PNG 1×1 điểm ảnh, đủ để Image.memory nhận.
const _pixel =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';

/// Giả lập phần native của một máy Android đã liên kết và thiết lập xong.
class FakeAndroid {
  /// Quyền và trạng thái phần native báo lên. Máy cũ thì không có hai mục webFilter và screen.
  Map<String, bool> permissions = {
    'usage': true,
    'overlay': true,
    'webFilter': false,
    'screen': false,
  };

  /// Máy của bố mẹ thì không liên kết với tài khoản con nào.
  bool linked = true;
  final opened = <String>[];
  String? copied;

  void install(TestDefaultBinaryMessenger messenger) {
    messenger.setMockMethodCallHandler(const MethodChannel('quanlybe/guard'), (call) async {
      switch (call.method) {
        case 'getStatus':
          return {
            'linked': linked,
            'childName': linked ? 'Bi' : '',
            'active': true,
            'locked': false,
            'remainingMs': 15 * 60000,
            'sessionMinutes': 15,
            'requiredCount': 3,
            'level': 'grade1',
            'kinds': ['math'],
            'guardSettings': true,
            'permissions': permissions,
          };
        case 'openPermission':
          opened.add(call.arguments as String);
      }
      return null;
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
  }
}

void main() {
  setUpAll(() async {
    final loader = FontLoader(readingFont)
      ..addFont(rootBundle.load('assets/fonts/Andika-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Andika-Bold.ttf'));
    await loader.load();
  });

  Future<void> start(
    WidgetTester tester, {
    required Map<String, Object> prefs,
    required FakeAndroid device,
    http.Client? client,
  }) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(prefs);
    device.install(tester.binding.defaultBinaryMessenger);
    await tester.pumpWidget(QuanLyBeApp(state: await AppState.load(client: client)));
    await tester.pumpAndSettle();
  }

  group('máy của bé', () {
    late FakeAndroid device;
    setUp(() => device = FakeAndroid());

    Future<void> openPermissions(WidgetTester tester) async {
      await start(tester, prefs: {'setupDone': true}, device: device);
      Navigator.of(tester.element(find.byType(Scaffold)))
          .push(MaterialPageRoute<void>(builder: (_) => const PermissionsPage()));
      await tester.pumpAndSettle();
    }

    testWidgets('phải đồng ý trước khi mở Hỗ trợ tiếp cận', (tester) async {
      await openPermissions(tester);
      expect(find.text('Cho bố mẹ xem màn hình'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Bật'));
      await tester.pumpAndSettle();
      expect(find.textContaining('chỉ khi bố mẹ đang mở'), findsOneWidget);
      await tester.tap(find.text('Không đồng ý'));
      await tester.pumpAndSettle();
      expect(device.opened, isEmpty);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Bật'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đồng ý'));
      await tester.pumpAndSettle();
      expect(device.opened, ['screen']);

      await tester.tap(find.textContaining('Mục bị mờ'));
      await tester.pumpAndSettle();
      expect(device.opened, ['screen', 'appDetails']);
    });

    testWidgets('chép sẵn tên bộ lọc rồi mở phần mạng', (tester) async {
      await openPermissions(tester);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cài đặt'));
      await tester.pumpAndSettle();
      expect(find.text(webFilterHost), findsOneWidget);

      await tester.tap(find.text('Chép và mở Cài đặt'));
      await tester.pumpAndSettle();
      expect(device.copied, webFilterHost);
      expect(device.opened, ['webFilter']);
    });

    testWidgets('đã bật thì hiện dấu đã cấp', (tester) async {
      device.permissions = {...device.permissions, 'webFilter': true, 'screen': true};
      await openPermissions(tester);
      expect(find.widgetWithText(OutlinedButton, 'Cài đặt'), findsNothing);
      expect(find.widgetWithText(OutlinedButton, 'Bật'), findsNothing);
      expect(find.textContaining('Mục bị mờ'), findsNothing);
    });

    testWidgets('máy cũ không làm được thì không hiện hai mục mới', (tester) async {
      device.permissions = {'usage': true, 'overlay': true};
      await openPermissions(tester);
      expect(find.text('Chặn web người lớn'), findsNothing);
      expect(find.text('Cho bố mẹ xem màn hình'), findsNothing);
    });
  });

  group('máy của bố mẹ', () {
    late List<String> requests;
    late Map<String, dynamic> report;

    /// Null khi máy chủ chưa có ảnh nào.
    late int? takenAt;

    http.Client server() => MockClient((request) async {
      final path = request.url.path.replaceFirst('/api/', '');
      if (path == 'release') return http.Response('{"android":null}', 200);
      requests.add('${request.method} $path ${request.body}'.trim());
      final reply = switch ('${request.method} $path') {
        'GET children' => {
          'children': [
            {
              'id': 7,
              'name': 'Bi',
              'active': true,
              'session_minutes': 15,
              'required_count': 3,
              'level': 'grade1',
              'kinds': ['math'],
              'devices': [
                {
                  'id': 1,
                  'name': 'Điện thoại',
                  'platform': 'android',
                  'grants': 0,
                  'linked_at': DateTime.now().toUtc().toIso8601String(),
                  'seen_at': DateTime.now().toUtc().toIso8601String(),
                  'location': null,
                  'report': report,
                },
              ],
            },
          ],
        },
        'POST devices/1/screen' => {
          'screen': takenAt == null
              ? null
              : {
                  'taken_at': takenAt,
                  'app': 'YouTube',
                  // Máy chủ không gửi lại ảnh bố mẹ đã có.
                  if (!request.body.contains('$takenAt')) 'image': _pixel,
                },
        },
        'DELETE devices/1/screen' => null,
        _ => {'message': 'Không có'},
      };
      return http.Response.bytes(utf8.encode(jsonEncode(reply ?? {})), reply == null ? 204 : 200);
    });

    setUp(() {
      requests = [];
      takenAt = DateTime(2026, 12, 21, 14, 3, 9).millisecondsSinceEpoch;
      report = {
        'ready': true,
        'locked': false,
        'remaining_ms': 600000,
        'played_ms': 300000,
        'locks': 0,
        'apps': <Object>[],
        'results': <Object>[],
        'questions': <Object>[],
        'screen': true,
        'web_filter': true,
      };
    });

    Future<void> openChild(WidgetTester tester) async {
      await start(
        tester,
        prefs: {'role': 'admin', 'adminToken': 'tok'},
        device: FakeAndroid()..linked = false,
        client: server(),
      );
      await tester.tap(find.text('Bi'));
      await tester.pumpAndSettle();
    }

    testWidgets('xem màn hình, đóng trang thì báo máy chủ thôi xem', (tester) async {
      await openChild(tester);
      expect(find.textContaining('Chặn web người lớn: đang bật'), findsOneWidget);

      await tester.tap(find.text('Xem màn hình'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Màn hình ·'), findsOneWidget);
      expect(find.bySemanticsLabel('Màn hình máy của bé lúc 14:03:09'), findsOneWidget);
      expect(find.textContaining('YouTube, lúc 14:03:09'), findsOneWidget);
      expect(requests.last, 'POST devices/1/screen {}');

      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(requests.last, 'POST devices/1/screen {"after":$takenAt}');
      expect(find.bySemanticsLabel('Màn hình máy của bé lúc 14:03:09'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(requests.last, 'DELETE devices/1/screen');

      final asked = requests.length;
      await tester.pump(const Duration(seconds: 7));
      expect(requests.skip(asked).where((r) => r.contains('screen')), isEmpty);
    });

    testWidgets('máy của bé chưa bật quyền thì chỉ cách bật', (tester) async {
      report = {...report, 'screen': false, 'web_filter': false};
      await openChild(tester);
      expect(find.textContaining('Chặn web người lớn: chưa bật'), findsOneWidget);

      takenAt = null;
      await tester.tap(find.text('Xem màn hình'));
      await tester.pumpAndSettle();
      expect(find.textContaining('chưa bật “Cho bố mẹ xem màn hình”'), findsOneWidget);
      expect(find.byType(Image), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(requests.last, 'DELETE devices/1/screen');
    });
  });
}
