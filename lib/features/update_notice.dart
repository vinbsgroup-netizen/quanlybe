import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_state.dart';
import '../theme.dart';

/// Báo có bản mới, kèm nút cập nhật. Đang dùng bản mới nhất thì không hiện gì.
class UpdateNotice extends StatefulWidget {
  const UpdateNotice({super.key});

  @override
  State<UpdateNotice> createState() => _UpdateNoticeState();
}

class _UpdateNoticeState extends State<UpdateNotice> {
  bool _busy = false;
  String? _error;

  Future<void> _install(String url) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppScope.read(context).bridge.installUpdate(url);
    } on PlatformException catch (error) {
      _error = error.message;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final update = AppScope.of(context).update;
    if (update == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Có bản mới ${update.version}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tải xong, máy sẽ hỏi trước khi cài. Lần đầu cần cho phép VinBS Kids cài ứng dụng. Tài '
            'khoản và cài đặt được giữ nguyên.',
            style: TextStyle(fontSize: 16, color: Palette.muted),
          ),
          if (_error case final error?) ...[
            const SizedBox(height: 8),
            Text(error, style: const TextStyle(fontSize: 16, color: Palette.coral)),
          ],
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _busy ? null : () => _install(update.url),
            child: Text(_busy ? 'Đang tải…' : 'Cập nhật'),
          ),
        ],
      ),
    );
  }
}
