import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../exercises/exercise.dart';
import '../features/report_widgets.dart';
import '../features/privacy_link.dart';
import '../features/update_notice.dart';
import '../theme.dart';
import 'admin_state.dart';
import 'child_account.dart';
import 'child_page.dart';

/// Danh sách tài khoản con của tài khoản quản trị.
class ChildrenPage extends StatelessWidget {
  const ChildrenPage({super.key});

  Future<void> _add(BuildContext context, AdminState admin) async {
    final id = await showDialog<int>(
      context: context,
      builder: (_) => _NewChildDialog(admin: admin),
    );
    if (id != null && context.mounted) _open(context, admin, id);
  }

  void _open(BuildContext context, AdminState admin, int id) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChildPage(admin: admin, id: id),
    ),
  );

  Future<void> _signOut(BuildContext context, AdminState admin) async {
    final agreed = await confirm(
      context,
      title: 'Đăng xuất?',
      body: 'Máy của bé vẫn tiếp tục như đang cài đặt.',
      action: 'Đăng xuất',
    );
    if (agreed) await admin.signOut();
  }

  void _deleteAccount(BuildContext context, AdminState admin) => showDialog<void>(
    context: context,
    builder: (_) => _DeleteAccountDialog(admin: admin),
  );

  @override
  Widget build(BuildContext context) {
    final admin = AppScope.read(context).admin;
    return ListenableBuilder(
      listenable: admin,
      builder: (context, _) {
        final children = admin.children;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Các bé'),
            actions: [
              PopupMenuButton<void Function()>(
                tooltip: 'Tài khoản',
                onSelected: (action) => action(),
                itemBuilder: (_) => [
                  PopupMenuItem(enabled: false, child: Text(admin.email)),
                  PopupMenuItem(
                    value: () => _signOut(context, admin),
                    child: const Text('Đăng xuất'),
                  ),
                  PopupMenuItem(
                    value: () => _deleteAccount(context, admin),
                    child: const Text('Xoá tài khoản'),
                  ),
                  const PopupMenuItem(
                    value: openPrivacyPolicy,
                    child: Text('Chính sách quyền riêng tư'),
                  ),
                ],
              ),
            ],
          ),
          floatingActionButton: children == null
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _add(context, admin),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Thêm bé', style: TextStyle(fontSize: 17)),
                ),
          body: RefreshIndicator(
            onRefresh: admin.refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                const UpdateNotice(),
                if (admin.problem case final problem?) ProblemNote(problem),
                if (children == null && admin.problem == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 80),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                if (children != null && children.isEmpty)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(24, 60, 24, 0),
                    child: Text(
                      'Chưa có tài khoản con. Bấm “Thêm bé”, rồi lấy mã để liên kết máy của bé.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 18, color: Palette.muted),
                    ),
                  ),
                for (final child in children ?? const <ChildAccount>[])
                  ListTile(
                    leading: Icon(
                      child.watching ? Icons.verified_user_rounded : Icons.shield_outlined,
                      color: child.watching ? Palette.leaf : Palette.muted,
                      size: 32,
                    ),
                    title: Text(
                      child.name,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(child.statusLine, style: const TextStyle(fontSize: 16)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _open(context, admin, child.id),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Dòng báo lần tải gần nhất không thành công, số liệu bên dưới có thể đã cũ.
class ProblemNote extends StatelessWidget {
  const ProblemNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
    child: Text(text, style: const TextStyle(fontSize: 16, color: Palette.coral)),
  );
}

class _NewChildDialog extends StatefulWidget {
  const _NewChildDialog({required this.admin});

  final AdminState admin;

  @override
  State<_NewChildDialog> createState() => _NewChildDialogState();
}

class _NewChildDialogState extends State<_NewChildDialog> {
  final _name = TextEditingController();
  Level _level = Level.grade1;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (_busy || name.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final child = await widget.admin.addChild(name, _level);
      if (mounted) Navigator.of(context).pop(child.id);
    } on AdminException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Thêm tài khoản con'),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _name,
          autofocus: true,
          maxLength: 50,
          textCapitalization: TextCapitalization.words,
          style: const TextStyle(fontSize: 18),
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            labelText: 'Tên của bé',
            counterText: '',
            errorText: _error,
            errorMaxLines: 3,
          ),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<Level>(
          initialValue: _level,
          decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Bé đang học'),
          items: [
            for (final level in Level.values)
              DropdownMenuItem(value: level, child: Text('${level.label}, ${level.age}')),
          ],
          onChanged: (level) => _level = level!,
        ),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Để sau')),
      TextButton(onPressed: _busy ? null : _save, child: const Text('Thêm')),
    ],
  );
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.admin});

  final AdminState admin;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_busy || _password.text.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Xoá xong thì AdminArea tự đóng hộp thoại này và về trang đăng nhập.
      await widget.admin.deleteAccount(_password.text);
    } on AdminException catch (error) {
      _error = error.message;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Xoá tài khoản quản trị?'),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Mọi tài khoản con và báo cáo trên máy chủ bị xoá hẳn. Máy của các bé thôi bị giám sát.',
          style: TextStyle(fontSize: 17),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _password,
          obscureText: true,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            labelText: 'Nhập mật khẩu để xác nhận',
            errorText: _error,
            errorMaxLines: 3,
          ),
          onSubmitted: (_) => _delete(),
        ),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Để sau')),
      TextButton(
        style: TextButton.styleFrom(foregroundColor: Palette.coral),
        onPressed: _busy ? null : _delete,
        child: const Text('Xoá hẳn'),
      ),
    ],
  );
}
