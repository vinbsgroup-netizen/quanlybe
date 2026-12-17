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

  Future<void> grantSession(int id) async => _replace(await _send('POST', 'children/$id/grant'));

  Future<void> removeChild(int id) async {
    await _send('DELETE', 'children/$id');
    _changes++;
    children?.removeWhere((child) => child.id == id);
    notifyListeners();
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
      404 => 'Tài khoản con này không còn nữa.',
      _ => 'Máy chủ đang gặp lỗi. Thử lại sau nhé.',
    });
  }
}
