import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/server.dart';
import '../exercises/exercise.dart';
import 'child_account.dart';

/// Lỗi có lời giải thích để hiện thẳng cho bố mẹ.
class AdminException implements Exception {
  const AdminException(this.message);

  final String message;
}

/// Phiên đăng nhập tài khoản quản trị và danh sách tài khoản con.
class AdminState extends ChangeNotifier {
  AdminState(this._prefs, this._client);

  final SharedPreferences _prefs;
  final http.Client _client;

  /// Null khi chưa tải được lần nào.
  List<ChildAccount>? children;

  /// Tăng mỗi khi có thay đổi, để bỏ qua danh sách tải về từ trước lúc thay đổi.
  int _changes = 0;

  /// Lý do lần tải gần nhất không thành công.
  String? problem;

  bool get signedIn => _prefs.containsKey('adminToken');

  /// Vẫn giữ sau khi đăng xuất, để lần sau chỉ cần nhập mật khẩu.
  String get email => _prefs.getString('adminEmail') ?? '';

  Future<void> signIn({
    required String email,
    required String password,
    required bool newAccount,
  }) async {
    final reply = await _send('POST', newAccount ? 'register' : 'login', {
      'email': email,
      'password': password,
    });
    await _prefs.setString('adminToken', reply['token'] as String);
    await _prefs.setString('adminEmail', reply['email'] as String);
    notifyListeners();
    await refresh();
  }

  Future<void> signOut() async {
    try {
      await _send('POST', 'logout');
    } on AdminException {
      // Mất mạng thì vẫn đăng xuất được trên máy này.
    }
    await _forget();
  }

  /// Xin máy chủ gửi thư có đường dẫn đặt mật khẩu mới. Lời nhắn trả về giống nhau dù email có tài
  /// khoản hay không, để không ai dò được email nào đã đăng ký.
  Future<String> requestPasswordReset(String email) async =>
      (await _send('POST', 'forgot-password', {'email': email}))['message'] as String? ??
      'Nếu email này có tài khoản, thư đặt lại mật khẩu vừa được gửi tới.';

  /// Xoá tài khoản quản trị, mọi tài khoản con và báo cáo trên máy chủ.
  Future<void> deleteAccount(String password) async {
    await _send('DELETE', 'account', {'password': password});
    await _prefs.remove('adminEmail');
    await _forget();
  }

  Future<void> refresh() async {
    final changes = _changes;
    try {
      final reply = await _send('GET', 'children');
      if (changes != _changes) return;
      children = [
        for (final child in reply['children'] as List)
          ChildAccount.fromJson(child as Map<String, dynamic>),
      ];
      problem = null;
    } on AdminException catch (error) {
      problem = error.message;
    }
    notifyListeners();
  }

  ChildAccount? find(int id) => children?.where((child) => child.id == id).firstOrNull;

  /// Tìm một máy theo mã máy, trong tất cả các bé.
  ChildDevice? findDevice(int deviceId) {
    for (final child in children ?? const <ChildAccount>[]) {
      for (final device in child.devices) {
        if (device.id == deviceId) return device;
      }
    }
    return null;
  }

  Future<ChildAccount> addChild(String name, Level level) async {
    final reply = await _send('POST', 'children', {'name': name, 'level': level.name});
    return _replace(reply);
  }

  Future<void> update(
    int id, {
    String? name,
    bool? active,
    int? sessionMinutes,
    int? requiredCount,
    Level? level,
    Set<ExerciseKind>? kinds,
  }) async {
    _replace(
      await _send('PATCH', 'children/$id', {
        'name': ?name,
        'active': ?active,
        'session_minutes': ?sessionMinutes,
        'required_count': ?requiredCount,
        'level': ?level?.name,
        if (kinds != null) 'kinds': [for (final kind in kinds) kind.name],
      }),
    );
  }

  /// Cho một máy cụ thể của bé thêm một lượt chơi.
  Future<void> grantSession(int deviceId) async =>
      _replace(await _send('POST', 'devices/$deviceId/grant'));

  /// Đổi tên một máy, để phân biệt khi bé dùng nhiều máy.
  Future<void> renameDevice(int deviceId, String name) async =>
      _replace(await _send('PATCH', 'devices/$deviceId', {'name': name}));

  /// Gỡ một máy khỏi hồ sơ bé. Máy đó thôi bị giám sát.
  Future<void> removeDevice(int deviceId) async =>
      _replace(await _send('DELETE', 'devices/$deviceId'));

  Future<void> removeChild(int id) async {
    await _send('DELETE', 'children/$id');
    _changes++;
    children?.removeWhere((child) => child.id == id);
    notifyListeners();
  }

  /// Ảnh màn hình mới nhất của một máy. Hỏi lại mỗi vài giây thì máy tiếp tục gửi ảnh; thôi hỏi thì
  /// máy tự dừng sau 30 giây. [after] là lúc chụp của ảnh đang có, để máy chủ không gửi lại.
  Future<ScreenShot?> watchScreen(int deviceId, {DateTime? after}) async {
    final reply = await _send('POST', 'devices/$deviceId/screen', {
      'after': ?after?.millisecondsSinceEpoch,
    });
    return switch (reply['screen']) {
      final Map<String, dynamic> screen => ScreenShot.fromJson(screen),
      _ => null,
    };
  }

  /// Vị trí mới nhất của một máy. Hỏi lại mỗi vài giây thì máy tiếp tục gửi; thôi hỏi thì máy tự
  /// dừng sau 30 giây.
  Future<ChildLocation?> watchLocation(int deviceId) async {
    final reply = await _send('POST', 'devices/$deviceId/locate');
    return switch (reply['location']) {
      final Map<String, dynamic> location => ChildLocation.fromJson(location),
      _ => null,
    };
  }

  /// Máy thôi gửi vị trí. Vị trí cũ vẫn giữ để xem lần sau.
  Future<void> stopLocating(int deviceId) async {
    try {
      await _send('DELETE', 'devices/$deviceId/locate');
    } on AdminException {
      // Mất mạng thì máy tự dừng sau 30 giây.
    }
  }

  /// Máy thôi gửi ảnh ngay, ảnh trên máy chủ bị xoá.
  Future<void> stopWatching(int deviceId) async {
    try {
      await _send('DELETE', 'devices/$deviceId/screen');
    } on AdminException {
      // Mất mạng thì máy tự dừng sau 30 giây, máy chủ tự xoá ảnh sau vài phút.
    }
  }

  /// Mã để nhập trên máy của bé, dùng được một lần trong 15 phút.
  Future<String> createLinkCode(int id) async =>
      (await _send('POST', 'children/$id/code'))['code'] as String;

  ChildAccount _replace(Map<String, dynamic> reply) {
    final child = ChildAccount.fromJson(reply['child'] as Map<String, dynamic>);
    _changes++;
    final list = children ??= [];
    final index = list.indexWhere((other) => other.id == child.id);
    index < 0 ? list.add(child) : list[index] = child;
    notifyListeners();
    return child;
  }

  Future<void> _forget() async {
    await _prefs.remove('adminToken');
    _changes++;
    children = null;
    problem = null;
    notifyListeners();
  }

  Future<Map<String, dynamic>> _send(String method, String path, [Object? body]) async {
    final token = _prefs.getString('adminToken');
    final request = http.Request(method, Uri.parse('$serverUrl/api/$path'))
      ..headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode(body);
    }
    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 15)),
      );
    } catch (error) {
      debugPrint('Không gọi được $path: $error');
      throw const AdminException('Không kết nối được máy chủ. Kiểm tra mạng rồi thử lại nhé.');
    }
    Map<String, dynamic> reply;
    try {
      reply = response.bodyBytes.isEmpty
          ? const {}
          : jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } on FormatException {
      reply = const {};
    }
    if (response.statusCode < 300) return reply;
    if (response.statusCode == 401 && token != null) {
      await _forget();
      throw const AdminException('Phiên đăng nhập đã hết hạn. Bố mẹ đăng nhập lại nhé.');
    }
    throw AdminException(switch (response.statusCode) {
      422 => reply['message'] as String? ?? 'Thông tin chưa hợp lệ.',
      429 => 'Thử quá nhiều lần. Đợi một phút rồi thử lại nhé.',
      // Máy chủ chưa cập nhật lên bản có chức năng này.
      404 when path == 'forgot-password' => 'Máy chủ chưa lấy lại mật khẩu được. Thử lại sau nhé.',
      404 => 'Tài khoản con này không còn nữa.',
      503 => reply['message'] as String? ?? 'Máy chủ đang bận. Thử lại sau nhé.',
      _ => 'Máy chủ đang gặp lỗi. Thử lại sau nhé.',
    });
  }
}
