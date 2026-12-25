import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quanlybe/core/app_state.dart';
import 'package:quanlybe/features/parent_page.dart';
import 'package:quanlybe/main.dart';
import 'package:quanlybe/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Giả lập phần native Android. `linked=false` để đóng vai máy của bố mẹ.
class FakeAndroid {
  bool linked = true;
  Map<String, bool> permissions = {
    'usage': true,
    'overlay': true,
    'location': false,
    'locationBackground': false,
  };
  final opened = <String>[];
  final maps = <String>[];

  void install(TestDefaultBinaryMessenger messenger) {
    messenger.setMockMethodCallHandler(const MethodChannel('quanlybe/guard'), (call) async {
      switch (call.method) {
        case 'getStatus':
          return {
            'linked': linked,
            'childName': linked ? 'Bi' : '',
            'active': true,
            'locked': false,
            'remainingMs': 900000,
            'sessionMinutes': 15,
            'requiredCount': 3,
            'level': 'grade1',
            'kinds': ['math'],
            'guardSettings': true,
            'permissions': permissions,
          };
        case 'openPermission':
          opened.add(call.arguments as String);
        case 'openMap':
          final a = call.arguments as Map;
          maps.add('${a['lat']},${a['lng']} ${a['label']}');
          return true;
      }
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

    testWidgets('phải đồng ý trước khi xin quyền vị trí', (tester) async {
      await openPermissions(tester);
      await tester.scrollUntilVisible(find.widgetWithText(OutlinedButton, 'Cho phép'), 200);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cho phép'));
      await tester.pumpAndSettle();
      expect(find.textContaining('chỉ được lấy khi bố mẹ đang mở trang'), findsOneWidget);

      await tester.tap(find.text('Không đồng ý'));
      await tester.pumpAndSettle();
      expect(device.opened, isEmpty);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Cho phép'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đồng ý'));
      await tester.pumpAndSettle();
      expect(device.opened, ['location']);
    });

    testWidgets('cấp khi dùng rồi thì nhắc chọn mọi lúc', (tester) async {
      device.permissions = {...device.permissions, 'location': true};
      await openPermissions(tester);
      await tester.scrollUntilVisible(find.textContaining('Mới cho phép khi đang dùng'), 200);
      // Bấm nhắc thì mở Cài đặt luôn, không hỏi đồng ý lại (đã cấp khi dùng rồi).
      await tester.tap(find.textContaining('Mới cho phép khi đang dùng'));
      await tester.pumpAndSettle();
      expect(device.opened, ['location']);
    });

    testWidgets('đã cho phép mọi lúc thì không còn nhắc', (tester) async {
      device.permissions = {...device.permissions, 'location': true, 'locationBackground': true};
      await openPermissions(tester);
      await tester.scrollUntilVisible(find.text('Vị trí'), 200);
      expect(find.textContaining('Mới cho phép khi đang dùng'), findsNothing);
    });
  });

  group('máy của bố mẹ', () {
    late List<String> requests;
    late Map<String, dynamic>? location;

    http.Client server() => MockClient((request) async {
      final path = request.url.path.replaceFirst('/api/', '');
      if (path == 'release') return http.Response('{"android":null}', 200);
      requests.add('${request.method} $path');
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
                  'name': null,
                  'platform': 'android',
                  'grants': 0,
                  'linked_at': DateTime.now().toUtc().toIso8601String(),
                  'seen_at': DateTime.now().toUtc().toIso8601String(),
                  'location': location,
                  'report': {
                    'ready': true,
                    'locked': false,
                    'remaining_ms': 600000,
                    'played_ms': 0,
                    'locks': 0,
                    'apps': <Object>[],
                    'results': <Object>[],
                    'questions': <Object>[],
                    'location': true,
                  },
                },
              ],
            },
          ],
        },
        'POST devices/1/locate' => {'location': location},
        'DELETE devices/1/locate' => null,
        _ => {'message': 'Không có'},
      };
      return http.Response.bytes(utf8.encode(jsonEncode(reply ?? {})), reply == null ? 204 : 200);
    });

    setUp(() {
      requests = [];
      location = {
        'lat': 21.0278,
        'lng': 105.8342,
        'accuracy': 18.0,
        'at': DateTime(2026, 12, 21, 14, 3, 9).millisecondsSinceEpoch,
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

    testWidgets('xem vị trí, mở bản đồ, đóng trang thì báo thôi xem', (tester) async {
      final device = FakeAndroid()..linked = false;
      await start(
        tester,
        prefs: {'role': 'admin', 'adminToken': 'tok'},
        device: device,
        client: server(),
      );
      await tester.tap(find.text('Bi'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Xem đang ở đâu'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Vị trí ·'), findsOneWidget);
      expect(find.textContaining('21.027800'), findsOneWidget);
      expect(find.textContaining('Sai số khoảng 18 m'), findsOneWidget);
      expect(requests.last, 'POST devices/1/locate');

      await tester.tap(find.text('Mở trong bản đồ'));
      await tester.pumpAndSettle();
      expect(device.maps, ['21.0278,105.8342 Máy Android']);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(requests.last, 'DELETE devices/1/locate');
    });

    testWidgets('máy của bé chưa có vị trí thì chỉ cách bật', (tester) async {
      location = null;
      await openChild(tester);
      await tester.tap(find.text('Xem đang ở đâu'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('Đang chờ máy của bé gửi vị trí'), findsOneWidget);
      // Màn chờ có vòng quay chạy mãi, nên quay lại để dừng bộ đếm giờ trước khi kết thúc.
      await tester.pageBack();
      await tester.pumpAndSettle();
    });
  });
}
