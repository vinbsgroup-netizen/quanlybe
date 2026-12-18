import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/guard_bridge.dart';
import '../theme.dart';
import 'apps_page.dart';
import 'permissions_list.dart';
import 'pin_pad.dart';
import 'recovery_code_view.dart';
import 'report_widgets.dart';
import 'update_notice.dart';

/// Hỏi PIN rồi mở khu vực bố mẹ.
void openParentArea(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Builder(
                builder: (context) => ParentPinPrompt(
                  title: 'Khu vực bố mẹ',
                  onUnlocked: () => Navigator.of(context)
                      .pushReplacement(MaterialPageRoute<void>(builder: (_) => const ParentPage())),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class ParentPage extends StatelessWidget {
  const ParentPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final status = state.status;

    void open(Widget page) =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

    return Scaffold(
      appBar: AppBar(title: const Text('Khu vực bố mẹ')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          const UpdateNotice(),
          ListTile(
            title: Text('Tài khoản con: ${status.childName}', style: titleStyle),
            subtitle: Text(_statusLine(status)),
          ),
          if (!status.ready)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Palette.coral),
                onPressed: () => open(const PermissionsPage()),
                child: const Text('Cấp quyền còn thiếu'),
              ),
            ),
          if (status.active)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
              child: OutlinedButton(
                onPressed: () async {
                  await state.bridge.grantSession();
                  await state.refresh();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Bé được chơi ${status.sessionMinutes} phút từ bây giờ.'),
                    ),
                  );
                },
                child: Text('Cho chơi ${status.sessionMinutes} phút, không cần làm bài'),
              ),
            ),
          const SectionHeader('Hôm nay'),
          TodaySummary(
            played: onIOS ? null : status.playedToday,
            apps: status.usageToday,
            locks: status.locksToday,
            results: status.results,
          ),
          const SectionHeader('Giờ chơi và bài tập'),
          ListTile(
            title: Text(
              '${status.sessionMinutes} phút mỗi lượt, đúng ${status.requiredCount} bài, '
              '${status.level.label}',
              style: titleStyle,
            ),
            subtitle: const Text('Đổi trên máy của bố mẹ, trong tài khoản quản trị'),
          ),
          const SectionHeader('Thiết bị'),
          ListTile(
            title: const Text('Ứng dụng bị tính giờ', style: titleStyle),
            subtitle: Text(onIOS ? 'Chọn nhóm hoặc từng ứng dụng' : 'Game và video được chọn sẵn'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => open(const AppsPage()),
          ),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            title: Text(
              onIOS ? 'Không cho xoá ứng dụng' : 'Khoá phần Cài đặt của máy',
              style: titleStyle,
            ),
            subtitle: Text(
              onIOS
                  ? 'Không chỉnh được ngày giờ của máy. Riêng ứng dụng này chỉ chặn xoá được khi máy dùng '
                        'tài khoản trẻ em'
                  : 'Cần PIN để mở Cài đặt, cài hoặc gỡ ứng dụng',
            ),
            value: status.guardSettings,
            onChanged: state.setGuardSettings,
          ),
          ListTile(
            title: const Text('Quyền của ứng dụng', style: titleStyle),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => open(const PermissionsPage()),
          ),
          ListTile(
            title: const Text('Đổi mã PIN', style: titleStyle),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => open(const _ChangePinPage()),
          ),
          ListTile(
            title: const Text('Tạo mã khôi phục mới', style: titleStyle),
            subtitle: const Text('Dùng khi quên PIN. Mã cũ sẽ hết hiệu lực'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => open(const _NewRecoveryPage()),
          ),
          ListTile(
            title: const Text('Gỡ liên kết', style: titleStyle),
            subtitle: const Text('Máy này thôi giám sát và thôi gửi báo cáo'),
            onTap: () => _unlink(context, state),
          ),
        ],
      ),
    );
  }

  Future<void> _unlink(BuildContext context, AppState state) async {
    final agreed = await confirm(
      context,
      title: 'Gỡ liên kết máy này?',
      body: 'Bé sẽ chơi không giới hạn cho tới khi bố mẹ nhập mã liên kết mới.',
      action: 'Gỡ liên kết',
    );
    if (!agreed) return;
    await state.unlink();
    if (context.mounted) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  static String _statusLine(GuardStatus status) {
    if (!status.active) return 'Chưa được kích hoạt. Bé chơi không giới hạn';
    if (!status.ready) return 'Chưa hoạt động vì thiếu quyền';
    if (status.locked) return 'Đang khoá, chờ bé làm bài';
    final remaining = status.remaining;
    return remaining == null ? 'Đang bật' : 'Bé còn ${(remaining.inSeconds / 60).ceil()} phút chơi';
  }
}

class PermissionsPage extends StatelessWidget {
  const PermissionsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Quyền của ứng dụng')),
    body: const SingleChildScrollView(
      padding: EdgeInsets.only(bottom: 40),
      child: PermissionsList(),
    ),
  );
}

class _ChangePinPage extends StatelessWidget {
  const _ChangePinPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Đổi mã PIN')),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: CreatePinPad(onCreated: () => Navigator.of(context).pop()),
      ),
    ),
  );
}

class _NewRecoveryPage extends StatelessWidget {
  const _NewRecoveryPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mã khôi phục')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: RecoveryCodeView(onSaved: () => Navigator.of(context).pop()),
    ),
  );
}
