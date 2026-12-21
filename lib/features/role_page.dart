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
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Chơi 15 phút, làm 3 bài, rồi chơi tiếp',
                    style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, height: 1.25),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Ứng dụng tính giờ bé chơi game và xem video. Hết giờ, màn hình khoá lại cho '
                    'tới khi bé đọc số, đọc chữ và làm phép tính đúng.',
                    style: TextStyle(fontSize: 18, color: Palette.muted),
                  ),
                  const SizedBox(height: 32),
                  FilledButton(
                    onPressed: () => state.setRole(DeviceRole.admin),
                    child: const Text('Đây là máy của bố mẹ'),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Tạo tài khoản quản trị, thêm tài khoản cho từng bé và xem bé làm bài. Làm máy '
                    'này trước.',
                    style: TextStyle(fontSize: 16, color: Palette.muted),
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton(
                    onPressed: () => state.setRole(DeviceRole.child),
                    child: const Text('Đây là máy của bé'),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Nhập mã liên kết lấy từ máy của bố mẹ.',
                    style: TextStyle(fontSize: 16, color: Palette.muted),
                  ),
                  const SizedBox(height: 24),
                  TextButton(
                    onPressed: () =>
                        Navigator.of(context)
                            .push(MaterialPageRoute<void>(builder: (_) => const TryPage())),
                    child: const Text('Làm thử câu hỏi', style: TextStyle(fontSize: 18)),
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
