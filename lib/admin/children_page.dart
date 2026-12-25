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

/// Màn hình chính của bố mẹ: ba mục ở thanh dưới — Các bé, Thiết bị, Cài đặt.
class ChildrenPage extends StatefulWidget {
  const ChildrenPage({super.key});

  @override
  State<ChildrenPage> createState() => _ChildrenPageState();
}

class _ChildrenPageState extends State<ChildrenPage> {
  int _index = 0;

  static const _titles = ['Các bé', 'Thiết bị', 'Cài đặt'];

  void _open(AdminState admin, int id) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChildPage(admin: admin, id: id),
    ),
  );

  Future<void> _add(AdminState admin) async {
    final id = await showDialog<int>(
      context: context,
      builder: (_) => _NewChildDialog(admin: admin),
    );
    if (id != null && mounted) _open(admin, id);
  }

  @override
  Widget build(BuildContext context) {
    final admin = AppScope.read(context).admin;
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_index])),
      body: IndexedStack(
        index: _index,
        children: [
          _ChildrenTab(admin: admin, onOpen: (id) => _open(admin, id)),
          _DevicesTab(admin: admin, onOpen: (id) => _open(admin, id)),
          _SettingsTab(admin: admin),
        ],
      ),
      floatingActionButton: _index == 0
          ? FloatingActionButton.extended(
              onPressed: () => _add(admin),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Thêm bé', style: TextStyle(fontSize: 17)),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.escalator_warning_outlined),
            selectedIcon: Icon(Icons.escalator_warning),
            label: 'Các bé',
          ),
          NavigationDestination(
            icon: Icon(Icons.devices_outlined),
            selectedIcon: Icon(Icons.devices),
            label: 'Thiết bị',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Cài đặt',
          ),
        ],
      ),
    );
  }
}

/// Danh sách các bé.
class _ChildrenTab extends StatelessWidget {
  const _ChildrenTab({required this.admin, required this.onOpen});

  final AdminState admin;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: admin,
    builder: (context, _) {
      final children = admin.children;
      return RefreshIndicator(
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
              const EmptyState(
                icon: Icons.child_care_rounded,
                title: 'Chưa có bé nào',
                message:
                    'Bấm “Thêm bé” ở góc dưới, rồi mở bé đó và bấm “Thêm máy” để liên kết máy '
                    'của bé.',
              ),
            const SizedBox(height: 6),
            for (final child in children ?? const <ChildAccount>[])
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                  leading: _ChildAvatar(name: child.name, watching: child.watching),
                  title: Text(
                    child.name,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(child.statusLine),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, color: Palette.muted),
                  onTap: () => onOpen(child.id),
                ),
              ),
          ],
        ),
      );
    },
  );
}

/// Tất cả các máy cần giám sát, gộp từ mọi bé.
class _DevicesTab extends StatelessWidget {
  const _DevicesTab({required this.admin, required this.onOpen});

  final AdminState admin;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: admin,
    builder: (context, _) {
      final children = admin.children;
      final rows = [
        for (final child in children ?? const <ChildAccount>[])
          for (final device in child.devices) (child: child, device: device),
      ];
      return RefreshIndicator(
        onRefresh: admin.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            if (admin.problem case final problem?) ProblemNote(problem),
            if (children != null && rows.isEmpty)
              const EmptyState(
                icon: Icons.devices_rounded,
                title: 'Chưa có máy nào',
                message: 'Vào mục “Các bé”, mở một bé rồi bấm “Thêm máy” để liên kết máy của bé.',
              ),
            const SizedBox(height: 6),
            for (final row in rows)
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                  leading: IconTile(
                    row.device.isIPhone ? Icons.phone_iphone_rounded : Icons.phone_android_rounded,
                    active: row.device.online,
                  ),
                  title: Text(
                    '${row.child.name} · ${row.device.label}',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(row.device.statusLine(row.child.active)),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, color: Palette.muted),
                  onTap: () => onOpen(row.child.id),
                ),
              ),
          ],
        ),
      );
    },
  );
}

/// Cài đặt tài khoản bố mẹ.
class _SettingsTab extends StatelessWidget {
  const _SettingsTab({required this.admin});

  final AdminState admin;

  Future<void> _signOut(BuildContext context) async {
    final agreed = await confirm(
      context,
      title: 'Đăng xuất?',
      body: 'Máy của bé vẫn tiếp tục như đang cài đặt.',
      action: 'Đăng xuất',
    );
    if (agreed) await admin.signOut();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: admin,
    builder: (context, _) => ListView(
      padding: const EdgeInsets.fromLTRB(0, 6, 0, 40),
      children: [
        GroupCard(
          children: [
            ListTile(
              leading: const IconTile(Icons.person_rounded),
              title: const Text('Tài khoản bố mẹ'),
              subtitle: Text(
                admin.hasPassword ? admin.email : '${admin.email}\nĐăng nhập bằng Google',
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        GroupCard(
          children: [
            ListTile(
              leading: const IconTile(Icons.logout_rounded),
              title: const Text('Đăng xuất'),
              trailing: const Icon(Icons.chevron_right_rounded, color: Palette.muted),
              onTap: () => _signOut(context),
            ),
            const Divider(indent: 76),
            ListTile(
              leading: const IconTile(Icons.privacy_tip_outlined),
              title: const Text('Chính sách quyền riêng tư'),
              trailing: const Icon(Icons.open_in_new_rounded, size: 20, color: Palette.muted),
              onTap: openPrivacyPolicy,
            ),
          ],
        ),
        const SizedBox(height: 6),
        GroupCard(
          children: [
            ListTile(
              leading: const IconTile(Icons.delete_forever_outlined, color: Palette.coral),
              title: const Text('Xoá tài khoản', style: TextStyle(color: Palette.coral)),
              subtitle: const Text('Xoá hẳn mọi bé và mọi báo cáo'),
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => _DeleteAccountDialog(admin: admin),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Chữ cái đầu tên bé trong vòng tròn; có dấu kiểm khi máy của bé đang được giám sát.
class _ChildAvatar extends StatelessWidget {
  const _ChildAvatar({required this.name, required this.watching});

  final String name;
  final bool watching;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 48,
    height: 48,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: watching ? Palette.mint : const Color(0xFFECF0EE),
          child: Text(
            name.isEmpty ? '?' : name.characters.first.toUpperCase(),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: watching ? Palette.forest : Palette.muted,
            ),
          ),
        ),
        if (watching)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: const Icon(Icons.verified_rounded, size: 18, color: Palette.leaf),
            ),
          ),
      ],
    ),
  );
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
          obscureText: widget.admin.hasPassword,
          keyboardType: widget.admin.hasPassword ? null : TextInputType.emailAddress,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            labelText: widget.admin.hasPassword
                ? 'Nhập mật khẩu để xác nhận'
                : 'Nhập email của tài khoản để xác nhận',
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
