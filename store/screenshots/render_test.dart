// Vẽ các màn hình thật của ứng dụng thành ảnh để đăng Google Play. Chạy trên Windows:
//   flutter test store/screenshots/render_test.dart
// Ảnh thô ra store/screenshots/raw; store/screenshots/compose.py ghép thành ảnh có chú thích.
// Tệp này là test nhưng nằm ngoài test/ để `flutter test` thường ngày không chạy nó.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quanlybe/admin/admin_area.dart';
import 'package:quanlybe/core/app_state.dart';
import 'package:quanlybe/features/home_page.dart';
import 'package:quanlybe/features/lock_page.dart';
import 'package:quanlybe/features/role_page.dart';
import 'package:quanlybe/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _outDir = 'store/screenshots/raw';
const _emojiFont = 'Segoe UI Emoji';
const _size = Size(1080, 2340);
const _ratio = 2.625;

const _minute = 60000;

/// Hồ sơ mẫu của bé, đúng khuôn `GET children` của `server/app/Http/Controllers/ChildController.php`.
Map<String, dynamic> _child(int id, String name, String level, List<Map<String, dynamic>> devices) => {
  'id': id,
  'name': name,
  'active': true,
  'session_minutes': 15,
  'required_count': 3,
  'level': level,
  'kinds': ['readNumber', 'readText', 'math'],
  'devices': devices,
};

/// Một máy của bé kèm báo cáo trong ngày nó gửi lên.
Map<String, dynamic> _device(int id, String? name, Map<String, dynamic> report) => {
  'id': id,
  'name': name,
  'platform': 'android',
  'grants': 0,
  'linked_at': DateTime.now().subtract(const Duration(days: 3)).toUtc().toIso8601String(),
  'seen_at': DateTime.now().subtract(const Duration(minutes: 1)).toUtc().toIso8601String(),
  'location': null,
  'report': {'screen': true, 'web_filter': true, 'location': true, ...report},
};

int _at(int minutesAgo) =>
    DateTime.now().subtract(Duration(minutes: minutesAgo)).millisecondsSinceEpoch;

final _children = [
  _child(1, 'Bống', 'grade1', [
    _device(1, 'Điện thoại', {
    'ready': true,
    'locked': false,
    'remaining_ms': 9 * _minute,
    'played_ms': 36 * _minute,
    'locks': 2,
    'apps': [
      {'label': 'Video hoạt hình', 'ms': 21 * _minute},
      {'label': 'Xếp hình vui', 'ms': 11 * _minute},
      {'label': 'Đua xe mini', 'ms': 4 * _minute},
    ],
    'results': {
      'readNumber': [2, 0],
      'readText': [2, 1],
      'math': [2, 0],
    },
    'questions': [
      {'at': _at(42), 'kind': 'readNumber', 'text': '47', 'solution': 'bốn mươi bảy', 'given': 'bốn mươi bảy', 'correct': true},
      {'at': _at(41), 'kind': 'readText', 'text': '🐟 con cá', 'solution': 'con cá', 'given': 'con cá', 'correct': true},
      {'at': _at(40), 'kind': 'math', 'text': '8 + 5 = ?', 'solution': '8 + 5 = 13', 'given': '13', 'correct': true},
      {'at': _at(12), 'kind': 'readText', 'text': '🦀 con cua', 'solution': 'con cua', 'given': 'con rùa', 'correct': false},
      {'at': _at(11), 'kind': 'readText', 'text': '🐝 con ong', 'solution': 'con ong', 'given': 'con ong', 'correct': true},
      {'at': _at(10), 'kind': 'readNumber', 'text': '62', 'solution': 'sáu mươi hai', 'given': 'sáu mươi hai', 'correct': true},
      {'at': _at(9), 'kind': 'math', 'text': '14 − 6 = ?', 'solution': '14 − 6 = 8', 'given': '8', 'correct': true},
    ],
    }),
    _device(2, 'Máy tính bảng', {
      'ready': true,
      'locked': false,
      'remaining_ms': 15 * _minute,
      'played_ms': 6 * _minute,
      'locks': 0,
      'apps': [
        {'label': 'Tô màu', 'ms': 6 * _minute},
      ],
      'results': <String, Object>{},
      'questions': <Object>[],
    }),
  ]),
  _child(2, 'Na', 'preschool', [
    _device(3, null, {
    'ready': true,
    'locked': true,
    'remaining_ms': 0,
    'played_ms': 15 * _minute,
    'locks': 1,
    'apps': [
      {'label': 'Video hoạt hình', 'ms': 15 * _minute},
    ],
    'results': {
      'readNumber': [1, 0],
    },
    'questions': [
      {'at': _at(1), 'kind': 'readNumber', 'text': '7', 'solution': 'bảy', 'given': 'bảy', 'correct': true},
      {'at': _at(0), 'kind': 'readText', 'text': '🐱 con mèo', 'solution': 'con mèo', 'given': null, 'correct': null},
    ],
    }),
  ]),
];

/// Ảnh màn hình mẫu máy của bé gửi lên khi bố mẹ xem: lấy luôn ảnh bài đọc vẽ ở test 3.
String? _childScreen() {
  final file = File('$_outDir/4-read.png');
  return file.existsSync() ? base64Encode(file.readAsBytesSync()) : null;
}

final _server = MockClient((request) async {
  final path = request.url.path.replaceFirst('/api/', '');
  final body = switch ('${request.method} $path') {
    'GET children' => {'children': _children},
    'GET release' => {'android': null},
    'POST devices/1/screen' => {
      'screen': {
        'taken_at': DateTime.now().subtract(const Duration(seconds: 2)).millisecondsSinceEpoch,
        'app': 'Quản Lý Bé',
        'image': _childScreen(),
      },
    },
    _ => {'message': 'Không có'},
  };
  return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
});

/// Trạng thái phần native của máy bé.
Map<String, Object?> _status({required bool locked, List<String> kinds = const ['readNumber', 'readText', 'math']}) => {
  'linked': true,
  'childName': 'Bống',
  'active': true,
  'locked': locked,
  'remainingMs': locked ? 0 : 12 * _minute,
  'sessionMinutes': 15,
  'requiredCount': 3,
  'level': 'grade1',
  'kinds': kinds,
  'results': {'readNumber': [2, 0], 'readText': [1, 0], 'math': [2, 0]},
  'guardSettings': true,
  'locksToday': 1,
  'usageToday': [
    {'label': 'Video hoạt hình', 'ms': 14 * _minute},
    {'label': 'Xếp hình vui', 'ms': 4 * _minute},
  ],
  'permissions': {'usage': true, 'overlay': true},
};

Future<void> _loadFonts() async {
  Future<ByteData> file(String path) async => ByteData.sublistView(File(path).readAsBytesSync());
  final flutterRoot = File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.parent.path;
  final material = '$flutterRoot/bin/cache/artifacts/material_fonts';
  await (FontLoader(readingFont)
        ..addFont(rootBundle.load('assets/fonts/Andika-Regular.ttf'))
        ..addFont(rootBundle.load('assets/fonts/Andika-Bold.ttf')))
      .load();
  await (FontLoader(uiFont)
        ..addFont(rootBundle.load('assets/fonts/BeVietnamPro-Regular.ttf'))
        ..addFont(rootBundle.load('assets/fonts/BeVietnamPro-Medium.ttf'))
        ..addFont(rootBundle.load('assets/fonts/BeVietnamPro-SemiBold.ttf'))
        ..addFont(rootBundle.load('assets/fonts/BeVietnamPro-Bold.ttf')))
      .load();
  await (FontLoader('MaterialIcons')..addFont(file('$material/materialicons-regular.otf'))).load();
  await (FontLoader('Roboto')
        ..addFont(file('$material/roboto-regular.ttf'))
        ..addFont(file('$material/roboto-medium.ttf'))
        ..addFont(file('$material/roboto-bold.ttf')))
      .load();
  // Điện thoại thật tự lấy emoji từ font hệ thống; môi trường test thì không, nên khai báo thêm.
  await (FontLoader(_emojiFont)..addFont(file('C:/Windows/Fonts/seguiemj.ttf'))).load();
}

ThemeData _theme() {
  final theme = buildTheme();
  return theme.copyWith(
    textTheme: theme.textTheme.apply(fontFamilyFallback: const [_emojiFont]),
    primaryTextTheme: theme.primaryTextTheme.apply(fontFamilyFallback: const [_emojiFont]),
  );
}

void main() {
  final shot = GlobalKey();
  late Map<String, Object?> status;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
    Directory(_outDir).createSync(recursive: true);
  });

  Future<AppState> start(WidgetTester tester, Widget home, {Map<String, Object> prefs = const {}}) async {
    tester.view.physicalSize = _size;
    tester.view.devicePixelRatio = _ratio;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(prefs);
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('quanlybe/guard'), (call) async {
      return switch (call.method) {
        'getStatus' => status,
        'buildNumber' => 4,
        'listApps' => const <Object>[],
        _ => null,
      };
    });
    // Máy có bộ nhận giọng nói tiếng Việt, nên bài đọc hiện nút micro như trên điện thoại thật.
    messenger.setMockMethodCallHandler(const MethodChannel('plugin.csdcorp.com/speech_to_text'), (call) async {
      return switch (call.method) {
        'initialize' || 'has_permission' => true,
        'locales' => ['vi_VN:Tiếng Việt'],
        _ => null,
      };
    });
    messenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => 1);
    final state = await AppState.load(client: _server);
    await tester.pumpWidget(
      RepaintBoundary(
        key: shot,
        child: AppScope(
          state: state,
          child: MaterialApp(debugShowCheckedModeBanner: false, theme: _theme(), home: home),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return state;
  }

  Future<void> save(WidgetTester tester, String name) async {
    await tester.pumpAndSettle();
    // Ảnh (logo, màn hình của bé) giải mã ngoài vòng giả lập thời gian của test, nên phải chờ thật.
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        await precacheImage((element.widget as Image).image, element);
      }
    });
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final boundary = shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: _ratio);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_outDir/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  /// Test tắt bóng đổ và vẽ viền đen thay vào; ảnh cho Play cần bóng đổ thật.
  void shotTest(String name, Future<void> Function(WidgetTester tester) body) =>
      testWidgets(name, (tester) async {
        debugDisableShadows = false;
        try {
          await body(tester);
        } finally {
          debugDisableShadows = true;
        }
      });

  shotTest('1 màn đầu tiên', (tester) async {
    status = {..._status(locked: false), 'linked': false};
    await start(tester, const RolePage());
    await save(tester, '1-role');
  });

  // Không đăng lên Play, chỉ để xem giao diện.
  shotTest('0 đăng nhập của bố mẹ', (tester) async {
    status = {..._status(locked: false), 'linked': false};
    await start(tester, const AdminArea(), prefs: {'role': 'admin', 'adminEmail': 'bo.me@example.com'});
    await save(tester, '0-sign-in');
  });

  shotTest('2 máy của bé còn giờ chơi', (tester) async {
    status = _status(locked: false);
    await start(tester, const HomePage(), prefs: {'role': 'child', 'setupDone': true});
    await save(tester, '2-home');
  });

  shotTest('3 hết giờ và bài đọc chữ', (tester) async {
    status = _status(locked: true, kinds: ['readText']);
    await start(tester, const LockPage(), prefs: {'role': 'child', 'setupDone': true});
    await save(tester, '3-locked');
    await tester.tap(find.text('Bắt đầu làm bài'));
    await save(tester, '4-read');
  });

  shotTest('5 làm xong bài', (tester) async {
    status = _status(locked: true, kinds: ['math']);
    await start(tester, const LockPage(), prefs: {'role': 'child', 'setupDone': true});
    await tester.tap(find.text('Bắt đầu làm bài'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      final parts = tester.widget<Text>(find.textContaining('= ?')).data!.split(' ');
      final (a, b) = (int.parse(parts[0]), int.parse(parts[2]));
      final answer = switch (parts[1]) {
        '+' => a + b,
        '×' => a * b,
        _ => a - b,
      };
      for (final digit in '$answer'.split('')) {
        await tester.tap(find.widgetWithText(InkWell, digit).first);
      }
      await tester.tap(find.bySemanticsLabel('Trả lời'));
      await tester.pump(const Duration(milliseconds: 1400));
      await tester.pumpAndSettle();
    }
    await save(tester, '5-done');
  });

  shotTest('6 bố mẹ xem các bé', (tester) async {
    status = {..._status(locked: false), 'linked': false};
    await start(tester, const AdminArea(), prefs: {'role': 'admin', 'adminToken': 'tok', 'adminEmail': 'bo.me@example.com'});
    await save(tester, '6-children');
    await tester.tap(find.text('Bống').first);
    await tester.pumpAndSettle();
    // Đầu trang là cài đặt dùng chung cho mọi máy của bé.
    await save(tester, '8-settings');
    // Kéo tới máy đầu tiên: nút xem màn hình, vị trí, giờ chơi và câu hỏi hôm nay.
    await tester.dragUntilVisible(find.text('Điện thoại'), find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    final scroll = Scrollable.ensureVisible(tester.element(find.text('Điện thoại')), alignment: 0.02);
    await tester.pumpAndSettle();
    await scroll;
    await save(tester, '7-child');

    await tester.tap(find.text('Xem màn hình').first);
    await tester.pumpAndSettle();
    await save(tester, '9-screen');
    // Rời trang để dừng hẹn giờ hỏi ảnh mới.
    await tester.pageBack();
    await tester.pumpAndSettle();
  });
}
