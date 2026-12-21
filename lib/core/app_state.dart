import 'dart:convert';

import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../admin/admin_state.dart';
import '../exercises/exercise.dart';
import 'guard_bridge.dart';
import 'pin_store.dart';
import 'server.dart';

enum DeviceRole {
  /// Máy của bố mẹ, đăng nhập tài khoản quản trị.
  admin,

  /// Máy của bé, gắn với một tài khoản con.
  child,
}

/// Bản mới hơn bản đang cài, kèm nơi tải về.
typedef AppUpdate = ({String version, String url});

/// Máy này là của ai, và trạng thái giám sát hiện tại nếu là máy của bé.
class AppState extends ChangeNotifier {
  AppState._(this._prefs, this.bridge, this.status, this._client)
    : pin = PinStore(_prefs),
      admin = AdminState(_prefs, _client);

  static Future<AppState> load({
    GuardBridge bridge = const GuardBridge(),
    http.Client? client,
  }) async {
    final (prefs, status) = await (SharedPreferences.getInstance(), bridge.status()).wait;
    return AppState._(prefs, bridge, status, client ?? http.Client());
  }

  final SharedPreferences _prefs;
  final http.Client _client;
  final GuardBridge bridge;
  final PinStore pin;
  final AdminState admin;
  GuardStatus status;

  /// Khoá của màn làm bài bé vừa hoàn thành. Còn giá trị này thì vẫn giữ màn chúc mừng, dù máy đã
  /// hết khoá, cho tới khi bé bấm chơi tiếp hoặc rời ứng dụng.
  Key? celebrating;

  DeviceRole? get role => DeviceRole.values.asNameMap()[_prefs.getString('role')];

  Future<void> setRole(DeviceRole? role) async {
    if (role == null) {
      await _prefs.remove('role');
    } else {
      await _prefs.setString('role', role.name);
    }
    notifyListeners();
  }

  Future<void> refresh() async {
    status = await bridge.status();
    notifyListeners();
  }

  /// Lấy lệnh mới từ tài khoản quản trị rồi vẽ lại.
  Future<void> sync() async {
    await bridge.sync();
    await refresh();
  }

  bool get setupDone => _prefs.getBool('setupDone') ?? false;

  Future<void> finishSetup() async {
    await bridge.configure(ready: true);
    await _prefs.setBool('setupDone', true);
    await sync();
  }

  // Do tài khoản quản trị cài đặt; máy của bé chỉ đọc.
  Level get level => status.level;
  int get requiredCount => status.requiredCount;
  Set<ExerciseKind> get kinds => status.kinds;

  Future<void> setGuardSettings(bool value) async {
    await bridge.configure(guardSettings: value);
    await refresh();
  }

  /// Gắn máy này với tài khoản con có [code].
  Future<void> link(String code) async {
    await bridge.link(serverUrl, code);
    // Máy đã thiết lập từ trước thì dùng được ngay, không phải đặt PIN lại.
    if (setupDone) await bridge.configure(ready: true);
    await sync();
  }

  Future<void> unlink() async {
    await bridge.unlink();
    await refresh();
  }

  /// Null khi đang dùng bản mới nhất hoặc chưa hỏi được máy chủ.
  AppUpdate? update;
  DateTime? _updateCheckedAt;
  static const _updateCheckEvery = Duration(hours: 1);

  /// Hỏi máy chủ xem có bản mới không. iPhone không cài được tệp tải về, còn bản Google Play do Play
  /// cập nhật, nên cả hai không hỏi.
  Future<void> checkUpdate() async {
    final checkedAt = _updateCheckedAt;
    if (onIOS || appFlavor == 'play') return;
    if (checkedAt != null && DateTime.now().difference(checkedAt) < _updateCheckEvery) return;
    try {
      final response = await _client
          .get(Uri.parse('$serverUrl/api/release'))
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return;
      final reply = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final latest = reply['android'] as Map<String, dynamic>?;
      final newer = latest != null && latest['build'] as int > await bridge.buildNumber();
      update = newer ? (version: latest['version'] as String, url: latest['url'] as String) : null;
      _updateCheckedAt = DateTime.now();
      notifyListeners();
    } catch (error) {
      // Không hỏi được thì ứng dụng vẫn dùng bình thường; lần mở sau hỏi lại.
      debugPrint('Không kiểm tra được bản mới: $error');
    }
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Dùng trong hàm xử lý sự kiện, khi không cần vẽ lại theo trạng thái.
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
