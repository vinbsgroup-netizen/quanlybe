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

/// Mở màn đăng nhập của bố mẹ (đã từng đăng nhập nên nhớ email), với máy chủ giả trả lời [reply].
Future<List<http.Request>> openSignIn(WidgetTester tester, http.Response Function() reply) async {
  final sent = <http.Request>[];
  final server = MockClient((request) async {
    final path = request.url.path.replaceFirst('/api/', '');
    if (path == 'release') return http.Response('{"android":null}', 200);
    if (path == 'auth-options') return http.Response('{"google":false}', 200);
    sent.add(request);
    return reply();
  });
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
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
  SharedPreferences.setMockInitialValues({'role': 'admin', 'adminEmail': 'me@example.com'});
  await tester.pumpWidget(QuanLyBeApp(state: await AppState.load(client: server)));
  await tester.pumpAndSettle();
  return sent;
}

http.Response json(int status, Map<String, Object> body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

void main() {
  setUpAll(() async {
    final loader = FontLoader(readingFont)
      ..addFont(rootBundle.load('assets/fonts/Andika-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Andika-Bold.ttf'));
    await loader.load();
  });

  testWidgets('quên mật khẩu: gửi email đang nhớ và hiện lời nhắn của máy chủ', (tester) async {
    const message = 'Nếu email này có tài khoản VinBS Kids, thư đặt lại mật khẩu vừa được gửi tới.';
    final sent = await openSignIn(tester, () => json(200, {'message': message}));

    expect(find.text('Đăng nhập tài khoản quản trị'), findsOneWidget);
    await tester.tap(find.text('Quên mật khẩu?'));
    await tester.pumpAndSettle();

    // Email đã điền sẵn từ màn đăng nhập.
    final dialog = find.byType(AlertDialog);
    expect(find.descendant(of: dialog, matching: find.text('me@example.com')), findsOneWidget);
    await tester.tap(find.text('Gửi thư'));
    await tester.pumpAndSettle();

    expect(sent.single.method, 'POST');
    expect(sent.single.url.path, '/api/forgot-password');
    expect(jsonDecode(sent.single.body), {'email': 'me@example.com'});
    expect(find.textContaining(message), findsOneWidget);

    await tester.tap(find.text('Xong'));
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
  });

  testWidgets('quên mật khẩu: máy chủ không gửi được thư thì báo lý do', (tester) async {
    await openSignIn(
      tester,
      () => json(503, {'message': 'Chưa gửi được thư. Thử lại sau ít phút nhé.'}),
    );

    await tester.tap(find.text('Quên mật khẩu?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gửi thư'));
    await tester.pumpAndSettle();

    expect(find.text('Chưa gửi được thư. Thử lại sau ít phút nhé.'), findsOneWidget);
    // Vẫn ở hộp thoại để thử lại.
    expect(find.text('Gửi thư'), findsOneWidget);
  });

  testWidgets('tạo tài khoản mới thì không hiện nút quên mật khẩu', (tester) async {
    await openSignIn(tester, () => json(200, {}));

    await tester.tap(find.text('Tạo tài khoản mới'));
    await tester.pumpAndSettle();
    expect(find.text('Quên mật khẩu?'), findsNothing);
  });
}
