import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_state.dart';
import '../theme.dart';

/// Nhập mã để gắn máy của bé với một tài khoản con.
class LinkPage extends StatefulWidget {
  const LinkPage({super.key});

  @override
  State<LinkPage> createState() => _LinkPageState();
}

class _LinkPageState extends State<LinkPage> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _code.text.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppScope.read(context).link(_code.text.trim());
    } on PlatformException catch (error) {
      _error = error.message;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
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
                  'Liên kết máy của bé',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Trên máy của bố mẹ, mở hồ sơ của bé rồi bấm “Thêm máy”.',
                  style: TextStyle(fontSize: 18),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _code,
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  enableSuggestions: false,
                  style: const TextStyle(fontSize: 24, letterSpacing: 3),
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    labelText: 'Mã liên kết',
                    errorText: _error,
                    errorMaxLines: 3,
                  ),
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: Text(_busy ? 'Đang liên kết…' : 'Liên kết'),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Sau khi liên kết, máy này gửi cho tài khoản quản trị: tên và thời gian các ứng '
                  'dụng bị tính giờ, số lần hết giờ, các câu hỏi và câu trả lời của bé trong ngày, '
                  'bộ lọc web có đang bật không. Nếu bố mẹ bật thêm quyền xem màn hình hoặc quyền vị '
                  'trí, máy gửi ảnh màn hình hoặc vị trí trong lúc bố mẹ đang xem. Khi bé đọc bài, '
                  'giọng nói do bộ nhận giọng nói '
                  'của Google hoặc Apple xử lý.',
                  style: TextStyle(fontSize: 16, color: Palette.muted),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _busy ? null : () => AppScope.read(context).setRole(null),
                  child: const Text('Đây không phải máy của bé', style: TextStyle(fontSize: 16)),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
