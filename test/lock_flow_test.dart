import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quanlybe/core/app_state.dart';
import 'package:quanlybe/exercises/exercise.dart';
import 'package:quanlybe/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Giả lập phần native: đang khoá cho tới khi được cho thêm giờ. Máy không có micro và giọng đọc.
class FakeDevice {
  bool locked = true;
  Level level = Level.grade1;
  Set<ExerciseKind> kinds = ExerciseKind.values.toSet();
  final calls = <String>[];

  /// Từng câu hỏi đã hiện và từng câu trả lời, đúng như gửi cho phần native.
  final log = <Map<Object?, Object?>>[];

  void install(TestDefaultBinaryMessenger messenger) {
    messenger.setMockMethodCallHandler(const MethodChannel('quanlybe/guard'), (call) async {
      calls.add(call.method);
      switch (call.method) {
        case 'getStatus':
          return {
            'linked': true,
            'childName': 'Bi',
            'active': true,
            'locked': locked,
            'remainingMs': locked ? 0 : 15 * 60000,
            'sessionMinutes': 15,
            'requiredCount': 3,
            'level': level.name,
            'kinds': [for (final kind in kinds) kind.name],
            'guardSettings': true,
            'permissions': {'usage': true, 'overlay': true},
          };
        case 'grantSession':
          locked = false;
        case 'recordQuestion' || 'recordResult':
          log.add(call.arguments as Map<Object?, Object?>);
      }
      return null;
    });
    for (final name in ['plugin.csdcorp.com/speech_to_text', 'flutter_tts']) {
      messenger.setMockMethodCallHandler(MethodChannel(name), (_) async => false);
    }
  }
}

void main() {
  late FakeDevice device;

  Future<AppState> start(WidgetTester tester, {required Set<ExerciseKind> kinds}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'setupDone': true});
    device = FakeDevice()
      ..kinds = kinds
      ..install(tester.binding.defaultBinaryMessenger);
    final state = await AppState.load();
    await tester.pumpWidget(QuanLyBeApp(state: state));
    await tester.tap(find.text('Bắt đầu làm bài'));
    await tester.pumpAndSettle();
    return state;
  }

  String equation(WidgetTester tester) =>
      tester.widget<Text>(find.textContaining('= ?')).data!.replaceAll(' = ?', '');

  int solve(String equation) {
    final parts = equation.split(' ');
    final (a, b) = (int.parse(parts[0]), int.parse(parts[2]));
    return parts[1] == '+' ? a + b : a - b;
  }

  Future<void> answer(WidgetTester tester, int value) async {
    for (final digit in '$value'.split('')) {
      await tester.tap(find.widgetWithText(InkWell, digit));
    }
    await tester.tap(find.bySemanticsLabel('Trả lời'));
    await tester.pump();
  }

  testWidgets('làm đúng ba bài mới được chơi tiếp', (tester) async {
    await start(tester, kinds: {ExerciseKind.math});
    for (var i = 0; i < 3; i++) {
      expect(device.locked, isTrue, reason: 'mới đúng $i bài');
      await answer(tester, solve(equation(tester)));
      expect(find.text('Đúng rồi!'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
    }
    expect(device.locked, isFalse);
    expect(find.text('Giỏi quá!'), findsOneWidget);

    // Nhịp đồng bộ 10 giây không được cướp màn chúc mừng khi bé chưa bấm chơi tiếp.
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(device.calls, contains('sync'));
    expect(find.text('Giỏi quá!'), findsOneWidget);
    await tester.tap(find.text('Chơi tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Bé còn 15 phút chơi'), findsOneWidget);
  });

  testWidgets('gửi câu hỏi và câu bé trả lời cho bố mẹ', (tester) async {
    await start(tester, kinds: {ExerciseKind.math});
    final question = equation(tester);
    expect(device.log, [
      {'kind': 'math', 'text': '$question = ?', 'solution': '$question = ${solve(question)}'},
    ]);
    final wrong = solve(question) + 1;
    await answer(tester, wrong);
    expect(device.log, hasLength(1), reason: 'còn được tính lại một lần');
    await answer(tester, wrong);
    expect(device.log.last, {'kind': 'math', 'correct': false, 'given': '$wrong'});
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(device.log, hasLength(3));
  });

  testWidgets('bố mẹ cho chơi thêm từ xa thì màn khoá tự đóng', (tester) async {
    await start(tester, kinds: {ExerciseKind.math});
    device.locked = false;
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(find.text('Bé còn 15 phút chơi'), findsOneWidget);
    expect(device.calls, isNot(contains('grantSession')));
  });

  testWidgets('làm sai không được tính và phải làm bài khác', (tester) async {
    await start(tester, kinds: {ExerciseKind.math});
    final first = equation(tester);
    final wrong = solve(first) + 1;
    await answer(tester, wrong);
    expect(find.text('Chưa đúng, bé tính lại nhé'), findsOneWidget);
    await answer(tester, wrong);
    expect(find.text('Chưa đúng. Đáp án là:'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(equation(tester), isNot(first));
    expect(find.bySemanticsLabel('Đã đúng 0 trên 3 bài'), findsOneWidget);
    expect(device.calls, isNot(contains('grantSession')));
  });

  testWidgets('không có micro thì bài đọc chuyển sang chọn đáp án', (tester) async {
    await start(tester, kinds: {ExerciseKind.readText});
    expect(find.text('Đây là gì? Bé chọn từ đúng'), findsOneWidget);
    expect(find.byIcon(Icons.mic_rounded), findsNothing);
  });

  testWidgets('đổi trình độ lúc đang khoá thì ra bài theo trình độ mới', (tester) async {
    final state = await start(tester, kinds: {ExerciseKind.readNumber});
    expect(find.text('Số này đọc là gì?'), findsOneWidget);
    device.level = Level.preschool;
    await state.refresh();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu làm bài'));
    await tester.pumpAndSettle();
    expect(find.text('Có mấy hình? Bé đếm rồi chọn số'), findsOneWidget);
  });
}
