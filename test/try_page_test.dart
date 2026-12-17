import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quanlybe/core/app_state.dart';
import 'package:quanlybe/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('làm thử câu hỏi mà không cần liên kết và không ghi báo cáo', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <String>[];
    messenger.setMockMethodCallHandler(const MethodChannel('quanlybe/guard'), (call) async {
      calls.add(call.method);
      if (call.method != 'getStatus') return null;
      return {
        'linked': false,
        'active': false,
        'locked': false,
        'remainingMs': null,
        'sessionMinutes': 15,
        'requiredCount': 3,
        'level': 'grade1',
        'kinds': ['readNumber', 'readText', 'math'],
        'guardSettings': true,
        'permissions': {'usage': true, 'overlay': true},
      };
    });
    for (final name in ['plugin.csdcorp.com/speech_to_text', 'flutter_tts']) {
      messenger.setMockMethodCallHandler(MethodChannel(name), (_) async => false);
    }
    String equation() => tester.widget<Text>(find.textContaining('= ?')).data!;

    await tester.pumpWidget(QuanLyBeApp(state: await AppState.load()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Làm thử câu hỏi'));
    await tester.pumpAndSettle();

    // Trả lời đúng thì tự sang câu mới.
    final first = equation();
    final parts = first.split(' ');
    final (a, b) = (int.parse(parts[0]), int.parse(parts[2]));
    for (final digit in '${parts[1] == '+' ? a + b : a - b}'.split('')) {
      await tester.tap(find.widgetWithText(InkWell, digit));
    }
    await tester.tap(find.bySemanticsLabel('Trả lời'));
    await tester.pump();
    expect(find.text('Đúng rồi!'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pumpAndSettle();
    expect(find.text('Đúng rồi!'), findsNothing);
    expect(equation(), isNot(first));

    final second = equation();
    await tester.tap(find.text('Câu khác'));
    await tester.pumpAndSettle();
    expect(equation(), isNot(second));

    // Máy không có micro thì bài đọc chuyển sang chọn đáp án, theo đúng lớp đang chọn.
    await tester.tap(find.text('Đọc số'));
    await tester.pumpAndSettle();
    expect(find.text('Số này đọc là gì?'), findsOneWidget);
    await tester.tap(find.text('Mầm non'));
    await tester.pumpAndSettle();
    expect(find.text('Có mấy hình? Bé đếm rồi chọn số'), findsOneWidget);

    expect(calls.toSet(), {'getStatus'});
  });
}
