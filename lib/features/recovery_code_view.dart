import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../theme.dart';

/// Tạo và hiện mã khôi phục. Rời màn hình là không xem lại được nữa.
class RecoveryCodeView extends StatefulWidget {
  const RecoveryCodeView({super.key, required this.onSaved});

  final VoidCallback onSaved;

  @override
  State<RecoveryCodeView> createState() => _RecoveryCodeViewState();
}

class _RecoveryCodeViewState extends State<RecoveryCodeView> {
  late final Future<String> _code = AppScope.read(context).pin.createRecoveryCode();

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text(
        'Ghi lại mã khôi phục',
        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      const Text(
        'Nếu quên PIN, đây là cách duy nhất để vào lại khu vực bố mẹ. Ghi ra giấy hoặc chụp bằng '
        'điện thoại của bố mẹ, đừng lưu trên máy của bé.',
        style: TextStyle(fontSize: 17, color: Palette.muted),
      ),
      const SizedBox(height: 24),
      FutureBuilder(
        future: _code,
        builder: (context, snapshot) => Container(
          padding: const EdgeInsets.all(24),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: FittedBox(
            child: Text(
              snapshot.data ?? '',
              style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w700, letterSpacing: 4),
            ),
          ),
        ),
      ),
      const SizedBox(height: 24),
      FilledButton(onPressed: widget.onSaved, child: const Text('Tôi đã ghi lại')),
    ],
  );
}
