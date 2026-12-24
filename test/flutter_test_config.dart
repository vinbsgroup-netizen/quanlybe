import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quanlybe/theme.dart';

/// Chạy trước mọi test: nạp phông thật của ứng dụng, để chữ được đo đúng cỡ như trên điện thoại.
/// Thiếu phông thì Flutter vẽ mỗi chữ thành một ô vuông rộng, dễ báo tràn chữ sai.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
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
  await testMain();
}
