import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'admin/admin_area.dart';
import 'core/app_state.dart';
import 'core/server.dart';
import 'features/home_page.dart';
import 'features/link_page.dart';
import 'features/lock_page.dart';
import 'features/role_page.dart';
import 'features/settings_gate_page.dart';
import 'features/setup_page.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  if (!serverUrlAllowed) {
    throw StateError('Build bản phát hành với --dart-define=SERVER_URL=https://...');
  }
  runApp(QuanLyBeApp(state: await AppState.load()));
}

class QuanLyBeApp extends StatefulWidget {
  const QuanLyBeApp({super.key, required this.state});

  final AppState state;

  @override
  State<QuanLyBeApp> createState() => _QuanLyBeAppState();
}

class _QuanLyBeAppState extends State<QuanLyBeApp> {
  final _navigator = GlobalKey<NavigatorState>();
  late final AppLifecycleListener _lifecycle;
  late final Timer _syncTimer;
  DateTime? _hiddenAt;

  /// Bố mẹ rời ứng dụng lâu hơn mức này thì khu vực bố mẹ tự đóng lại. Đủ để sang Cài đặt cấp quyền.
  static const _parentTimeout = Duration(minutes: 2);

  /// Dịch vụ nền đã tự đồng bộ; nhịp này để màn hình đang mở cập nhật ngay khi bố mẹ ra lệnh.
  static const _syncEvery = Duration(seconds: 10);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _hiddenAt = DateTime.now(),
      onResume: _onResume,
    );
    _syncTimer = Timer.periodic(_syncEvery, (_) {
      if (_hiddenAt == null && widget.state.status.linked) widget.state.sync();
    });
    widget.state.checkUpdate();
  }

  Future<void> _onResume() async {
    final state = widget.state;
    final hiddenAt = _hiddenAt;
    _hiddenAt = null; // Hộp thoại hỏi quyền cũng gây resume mà không hề ẩn ứng dụng.
    if (hiddenAt != null) state.celebrating = null;
    state.checkUpdate();
    await state.refresh();
    final away = hiddenAt == null ? Duration.zero : DateTime.now().difference(hiddenAt);
    final mustClose = state.status.settingsGate || away > _parentTimeout;
    if (state.setupDone && mustClose) {
      _navigator.currentState?.popUntil((route) => route.isFirst);
    }
  }

  @override
  void dispose() {
    _syncTimer.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    state: widget.state,
    child: MaterialApp(
      title: 'VinBS Kids',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigator,
      theme: buildTheme(),
      builder: (context, child) =>
          AnnotatedRegion<SystemUiOverlayStyle>(value: darkBarIcons, child: child!),
      home: const _Root(),
    ),
  );
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (!state.status.linked) {
      return switch (state.role) {
        null => const RolePage(),
        DeviceRole.admin => const AdminArea(),
        DeviceRole.child => const LinkPage(),
      };
    }
    if (!state.setupDone) return const SetupPage();
    if (state.status.settingsGate) return const SettingsGatePage();
    if (state.celebrating case final key?) return LockPage(key: key);
    if (state.status.locked) {
      // Bố mẹ đổi yêu cầu giữa chừng thì tạo lại lượt làm bài theo yêu cầu mới.
      final kinds = [for (final kind in state.kinds) kind.name].join(',');
      return LockPage(key: ValueKey('${state.level.name}|${state.requiredCount}|$kinds'));
    }
    return const HomePage();
  }
}
