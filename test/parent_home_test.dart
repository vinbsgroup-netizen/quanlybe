import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quanlybe/core/app_state.dart';
import 'package:quanlybe/main.dart';
import 'package:quanlybe/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Máy chủ giả: một bé "Bi" có một máy Android.
http.Client server() => MockClient((request) async {
  final path = request.url.path.replaceFirst('/api/', '');
  if (path == 'release') return http.Response('{"android":null}', 200);
  final body = switch ('${request.method} $path') {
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
              'location': null,
              'report': {
                'ready': true,
                'locked': false,
                'remaining_ms': 600000,
                'played_ms': 0,
                'locks': 0,
                'apps': <Object>[],
                'results': <Object>[],
                'questions': <Object>[],
              },
            },
          ],
        },
      ],
    },
    _ => {'message': 'Không có'},
  };
  return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
});

void main() {
  setUpAll(() async {
    final loader = FontLoader(readingFont)
      ..addFont(rootBundle.load('assets/fonts/Andika-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Andika-Bold.ttf'));
    await loader.load();
  });

  testWidgets('màn chính bố mẹ có ba mục: Các bé, Thiết bị, Cài đặt', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    // Phần native giả cho máy của bố mẹ (chưa liên kết).
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('quanlybe/guard'),
      (call) async => call.method == 'getStatus'
          ? {
              'linked': false,
              'childName': '',
              'active': false,
              'locked': false,
              'sessionMinutes': 15,
              'requiredCount': 3,
              'level': 'grade1',
              'kinds': <String>[],
              'guardSettings': true,
              'permissions': <String, bool>{},
            }
          : null,
    );
    SharedPreferences.setMockInitialValues({'role': 'admin', 'adminToken': 'tok'});
    await tester.pumpWidget(QuanLyBeApp(state: await AppState.load(client: server())));
    await tester.pumpAndSettle();

    // Mặc định ở mục "Các bé".
    expect(find.widgetWithText(AppBar, 'Các bé'), findsOneWidget);
    expect(find.text('Bi'), findsOneWidget);
    expect(find.widgetWithText(FloatingActionButton, 'Thêm bé'), findsOneWidget);

    // Mục "Thiết bị": liệt kê máy của bé, gộp theo tên bé.
    await tester.tap(find.widgetWithText(NavigationDestination, 'Thiết bị'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Thiết bị'), findsOneWidget);
    expect(find.text('Bi · Máy Android'), findsOneWidget);
    expect(find.widgetWithText(FloatingActionButton, 'Thêm bé'), findsNothing);

    // Mục "Cài đặt": tài khoản, đăng xuất, xoá tài khoản.
    await tester.tap(find.widgetWithText(NavigationDestination, 'Cài đặt'));
    await tester.pumpAndSettle();
    expect(find.text('Đăng xuất'), findsOneWidget);
    expect(find.text('Xoá tài khoản'), findsOneWidget);
  });
}
