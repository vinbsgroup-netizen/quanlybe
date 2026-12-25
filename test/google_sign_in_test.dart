import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quanlybe/admin/admin_state.dart';
import 'package:quanlybe/core/app_state.dart';
import 'package:quanlybe/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response json(int status, Object body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

/// Máy chủ giả: bật Google theo [google], ghi lại mọi yêu cầu.
class GoogleServer {
  GoogleServer({this.google = true});

  final bool google;
  final sent = <http.Request>[];

  late final client = MockClient((request) async {
    final path = request.url.path.replaceFirst('/api/', '');
    sent.add(request);
    return switch ('${request.method} $path') {
      'GET release' => json(200, {'android': null}),
      'GET auth-options' => json(200, {'google': google}),
      'POST google-login' => json(200, {
        'token': 'phien-google',
        'email': 'bo.me@gmail.com',
        'password': false,
      }),
      'GET children' => json(200, {'children': <Object>[]}),
      'DELETE account' => http.Response('', 204),
      _ => json(404, {'message': 'Không có'}),
    };
  });

  http.Request? find(String method, String path) =>
      sent.where((r) => r.method == method && r.url.path == '/api/$path').lastOrNull;
}

Future<GoogleServer> openSignIn(WidgetTester tester, {bool google = true}) async {
  final server = GoogleServer(google: google);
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
  SharedPreferences.setMockInitialValues({'role': 'admin'});
  await tester.pumpWidget(QuanLyBeApp(state: await AppState.load(client: server.client)));
  await tester.pumpAndSettle();
  return server;
}

void main() {
  late List<String> opened;
  setUp(() => opened = []);
  tearDown(() => AdminState.webSignIn = (url, scheme) => throw UnimplementedError());

  /// Giả như bố mẹ chọn tài khoản trong tab Google và máy chủ chuyển về ứng dụng bằng [back].
  void googleReturns(String back) => AdminState.webSignIn = (url, scheme) async {
    expect(scheme, 'com.vinbs.quanlybe');
    opened.add(url);
    return back;
  };

  testWidgets('tạo tài khoản bằng Google, rồi xoá bằng cách gõ lại email', (tester) async {
    googleReturns('com.vinbs.quanlybe://google?code=ma-mot-lan');
    final server = await openSignIn(tester);

    await tester.tap(find.text('Tiếp tục với Google'));
    await tester.pumpAndSettle();

    // Ứng dụng gửi verifier khớp với challenge đã mở trong tab.
    final challenge = Uri.parse(opened.single).queryParameters['challenge']!;
    expect(opened.single, startsWith('http://10.0.2.2:8080/auth/google?challenge='));
    final login = jsonDecode(server.find('POST', 'google-login')!.body) as Map<String, dynamic>;
    expect(login['code'], 'ma-mot-lan');
    final verifier = login['verifier'] as String;
    expect(
      base64UrlEncode(sha256.convert(ascii.encode(verifier)).bytes).replaceAll('=', ''),
      challenge,
    );

    // Vào màn chính; mục Cài đặt cho biết đăng nhập bằng Google.
    expect(find.text('Chưa có bé nào'), findsOneWidget);
    await tester.tap(find.text('Cài đặt'));
    await tester.pumpAndSettle();
    expect(find.text('bo.me@gmail.com\nĐăng nhập bằng Google'), findsOneWidget);

    await tester.tap(find.text('Xoá tài khoản'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nhập email của tài khoản để xác nhận'),
      'bo.me@gmail.com',
    );
    await tester.tap(find.text('Xoá hẳn'));
    await tester.pumpAndSettle();
    expect(jsonDecode(server.find('DELETE', 'account')!.body), {'email': 'bo.me@gmail.com'});
    expect(find.text('Tạo tài khoản quản trị'), findsOneWidget);
  });

  testWidgets('đóng tab Google thì ở lại màn đăng nhập, không báo lỗi', (tester) async {
    AdminState.webSignIn = (url, scheme) async => throw PlatformException(code: 'CANCELED');
    final server = await openSignIn(tester);

    await tester.tap(find.text('Tiếp tục với Google'));
    await tester.pumpAndSettle();

    expect(server.find('POST', 'google-login'), isNull);
    expect(find.text('Tạo tài khoản quản trị'), findsOneWidget);
    expect(find.text('Tiếp tục với Google'), findsOneWidget);
  });

  testWidgets('máy chủ báo lỗi về ứng dụng thì hiện lý do', (tester) async {
    googleReturns(
      'com.vinbs.quanlybe://google?error=${Uri.encodeQueryComponent('Chưa đăng nhập bằng Google.')}',
    );
    final server = await openSignIn(tester);

    await tester.tap(find.text('Tiếp tục với Google'));
    await tester.pumpAndSettle();

    expect(find.text('Chưa đăng nhập bằng Google.'), findsOneWidget);
    expect(server.find('POST', 'google-login'), isNull);
  });

  testWidgets('máy chủ chưa bật Google thì không hiện nút', (tester) async {
    await openSignIn(tester, google: false);
    expect(find.text('Tiếp tục với Google'), findsNothing);
  });

  testWidgets('iPhone không hiện nút Google', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      final server = await openSignIn(tester);
      expect(find.text('Tiếp tục với Google'), findsNothing);
      expect(server.find('GET', 'auth-options'), isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
