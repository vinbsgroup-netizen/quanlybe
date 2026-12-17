import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quanlybe/core/app_state.dart';
import 'package:quanlybe/exercises/exercise.dart';
import 'package:quanlybe/features/parent_page.dart';
import 'package:quanlybe/main.dart';
import 'package:quanlybe/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Giả lập GuardChannel.swift: trả về đúng những trường mà bản iOS có.
class FakeIPhone {
  bool ready = false;
  bool locked = false;
  List<String> kinds = [];
  bool screenTime = false;
  bool apps = false;

  /// Lỗi trả về cho lần xin quyền tới.
  String? refusal;

  void install(TestDefaultBinaryMessenger messenger) {
    messenger.setMockMethodCallHandler(const MethodChannel('quanlybe/guard'), (call) async {
      switch (call.method) {
        case 'getStatus':
          return {
            'linked': true,
            'childName': 'Bi',
            'active': ready,
            'locked': locked,
            'requiredCount': 3,
            'level': 'grade1',
            'kinds': kinds,
            'sessionMinutes': 15,
            'guardSettings': true,
            'locksToday': 2,
            'permissions': {'screenTime': screenTime, 'apps': apps, 'notifications': false},
          };
        case 'configure':
          ready = (call.arguments as Map)['ready'] as bool? ?? ready;
        case 'sync' || 'recordQuestion' || 'recordResult':
          break;
        case 'grantSession':
          locked = false;
        case 'openPermission':
          if (refusal case final message?) {
            refusal = null;
            throw PlatformException(code: 'guard', message: message);
          }
          if (call.arguments == 'screenTime') screenTime = true;
          if (call.arguments == 'apps') apps = true;
        case 'pickApps':
          return 3;
        default:
          throw MissingPluginException('iOS không có ${call.method}');
      }
      return null;
    });
    for (final name in ['plugin.csdcorp.com/speech_to_text', 'flutter_tts']) {
      messenger.setMockMethodCallHandler(MethodChannel(name), (_) async => false);
    }
  }
}

void main() {
  final onlyIOS = TargetPlatformVariant.only(TargetPlatform.iOS);
  late FakeIPhone phone;

  setUpAll(() async {
    // Dùng phông thật, vì phông mặc định của bộ kiểm thử rộng hơn nhiều và gây báo tràn sai.
    final loader = FontLoader(readingFont)
      ..addFont(rootBundle.load('assets/fonts/Andika-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Andika-Bold.ttf'));
    await loader.load();
  });

  Future<void> start(
    WidgetTester tester, {
    required Map<String, Object> prefs,
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(prefs);
    phone.install(tester.binding.defaultBinaryMessenger);
    await tester.pumpWidget(QuanLyBeApp(state: await AppState.load()));
    await tester.pumpAndSettle();
  }

  setUp(() => phone = FakeIPhone());

  testWidgets('chưa chọn ứng dụng thì chưa hoàn tất được', variant: onlyIOS, (tester) async {
    await start(tester, prefs: {'pin': 'da-dat'});
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    final blocked = find.widgetWithText(FilledButton, 'Cấp quyền bắt buộc để tiếp tục');
    expect(tester.widget<FilledButton>(blocked).onPressed, isNull);

    phone.refusal = 'Máy chưa đặt mật mã.';
    await tester.tap(find.text('Cấp quyền').first);
    await tester.pumpAndSettle();
    expect(find.text('Máy chưa đặt mật mã.'), findsOneWidget);

    await tester.tap(find.text('Cấp quyền').first);
    await tester.pumpAndSettle();
    expect(blocked, findsOneWidget, reason: 'mới có quyền, chưa chọn ứng dụng');

    await tester.tap(find.text('Chọn'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Hoàn tất'));
    await tester.tap(find.text('Hoàn tất'));
    await tester.pumpAndSettle();
    expect(phone.ready, isTrue);
    expect(find.text('Mỗi lượt bé được chơi 15 phút'), findsOneWidget);
  });

  testWidgets('khu vực bố mẹ không hiện số liệu iOS không có', variant: onlyIOS, (tester) async {
    phone
      ..ready = true
      ..screenTime = true
      ..apps = true;
    await start(tester, prefs: {'setupDone': true}, size: const Size(390, 1600));
    Navigator.of(tester.element(find.byType(Scaffold)))
        .push(MaterialPageRoute<void>(builder: (_) => const ParentPage()));
    await tester.pumpAndSettle();
    expect(find.text('Tài khoản con: Bi'), findsOneWidget);
    expect(find.text('Đang bật'), findsOneWidget);
    expect(find.text('Số lần hết giờ'), findsOneWidget);
    expect(find.text('Tổng giờ chơi'), findsNothing);
    expect(find.text('Không cho xoá ứng dụng'), findsOneWidget);
    expect(find.text('Khoá phần Cài đặt của máy'), findsNothing);
  });

  // Nội dung tràn khung sẽ làm kiểm thử báo lỗi.
  for (final (name, size) in [
    ('iPhone SE', const Size(375, 667)),
    ('iPad dọc', const Size(820, 1180)),
    ('iPad ngang', const Size(1180, 820)),
    ('iPad chia đôi màn hình', const Size(320, 1180)),
  ]) {
    for (final kind in ExerciseKind.values) {
      testWidgets('$name làm bài ${kind.label} không bị tràn', variant: onlyIOS, (tester) async {
        phone
          ..ready = true
          ..screenTime = true
          ..apps = true
          ..locked = true
          ..kinds = [kind.name];
        await start(tester, prefs: {'setupDone': true}, size: size);
        await tester.tap(find.text('Bắt đầu làm bài'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Nghe câu hỏi'), findsOneWidget);
      });
    }
  }
}
