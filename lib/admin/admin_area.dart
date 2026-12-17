import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import 'admin_state.dart';
import 'children_page.dart';
import 'sign_in_page.dart';

/// Toàn bộ phần dành cho tài khoản quản trị. Khi đang mở thì tự tải lại số liệu theo nhịp.
class AdminArea extends StatefulWidget {
  const AdminArea({super.key});

  @override
  State<AdminArea> createState() => _AdminAreaState();
}

class _AdminAreaState extends State<AdminArea> {
  late final AdminState _admin = AppScope.read(context).admin;
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  late bool _signedIn = _admin.signedIn;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onShow: _resume, onHide: () => _timer?.cancel());
    _admin.addListener(_onAdminChanged);
    _resume();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    _admin.removeListener(_onAdminChanged);
    super.dispose();
  }

  void _resume() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _refresh());
    _refresh();
  }

  void _refresh() {
    if (_admin.signedIn) _admin.refresh();
  }

  void _onAdminChanged() {
    if (_admin.signedIn == _signedIn) return;
    setState(() => _signedIn = _admin.signedIn);
    // Hết phiên đăng nhập thì các trang đang mở bên trên không còn dữ liệu để hiện.
    if (!_signedIn) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) => _signedIn ? const ChildrenPage() : const SignInPage();
}

/// Chạy một lệnh gửi lên máy chủ; không được thì báo lý do. Trả về true nếu thành công.
Future<bool> runAdmin(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
    return true;
  } on AdminException catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    }
    return false;
  }
}
