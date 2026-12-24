import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../theme.dart';
import 'privacy_link.dart';
import 'try_page.dart';

/// Màn đầu tiên: ứng dụng này đang nằm trên máy của ai.
class RolePage extends StatelessWidget {
  const RolePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(alignment: Alignment.centerLeft, child: AppLogo(size: 72)),
                  const SizedBox(height: 28),
                  const Text(
                    'Chơi 15 phút, làm 3 bài, rồi chơi tiếp',
                    style: TextStyle(
                      fontSize: 31,
                      fontWeight: FontWeight.w700,
                      height: 1.22,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Ứng dụng tính giờ bé chơi game và xem video. Hết giờ, màn hình khoá lại cho '
                    'tới khi bé đọc số, đọc chữ và làm phép tính đúng.',
                    style: TextStyle(fontSize: 16.5, height: 1.5, color: Palette.muted),
                  ),
                  const SizedBox(height: 32),
                  _RoleCard(
                    icon: Icons.family_restroom_rounded,
                    title: 'Đây là máy của bố mẹ',
                    body:
                        'Tạo tài khoản quản trị, thêm tài khoản cho từng bé và xem bé làm bài. '
                        'Làm máy này trước.',
                    highlighted: true,
                    onTap: () => state.setRole(DeviceRole.admin),
                  ),
                  const SizedBox(height: 12),
                  _RoleCard(
                    icon: Icons.child_care_rounded,
                    title: 'Đây là máy của bé',
                    body: 'Nhập mã liên kết lấy từ máy của bố mẹ.',
                    onTap: () => state.setRole(DeviceRole.child),
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.of(context)
                            .push(MaterialPageRoute<void>(builder: (_) => const TryPage())),
                    icon: const Icon(Icons.auto_stories_outlined),
                    label: const Text('Làm thử câu hỏi'),
                  ),
                  const SizedBox(height: 8),
                  const PrivacyPolicyButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Một lựa chọn lớn: biểu tượng, tên và một dòng giải thích.
class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onTap;

  /// Lựa chọn nên làm trước, tô nền đậm.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final foreground = highlighted ? Colors.white : Palette.ink;
    return Material(
      color: highlighted ? Palette.forest : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: highlighted ? BorderSide.none : const BorderSide(color: Palette.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: highlighted ? Colors.white.withValues(alpha: 0.14) : Palette.mint,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, size: 28, color: highlighted ? Colors.white : Palette.forest),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: foreground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.4,
                        color: highlighted ? const Color(0xFFCFE5DA) : Palette.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_rounded, color: highlighted ? Colors.white : Palette.forest),
            ],
          ),
        ),
      ),
    );
  }
}
