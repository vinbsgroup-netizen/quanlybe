import 'package:flutter/material.dart';

import '../theme.dart';

/// Bàn phím số to, dùng cho cả mã PIN lẫn phép tính.
class NumberKeys extends StatelessWidget {
  const NumberKeys({super.key, required this.onDigit, required this.onDelete, this.onSubmit});

  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;

  /// Có thì hiện nút xác nhận ở góc dưới bên phải.
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    Widget digit(String value) => _Key(
      onPressed: () => onDigit(value),
      child: Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
    );
    final delete = _Key(
      onPressed: onDelete,
      quiet: true,
      child: const Icon(Icons.backspace_outlined, semanticLabel: 'Xoá'),
    );
    final submit = onSubmit;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in const ['123', '456', '789'])
            Row(children: [for (final d in row.split('')) digit(d)]),
          Row(
            children: [
              if (submit != null) delete else const Spacer(),
              digit('0'),
              if (submit != null)
                _Key(
                  onPressed: submit,
                  color: Palette.sun,
                  child: const Icon(Icons.check_rounded, size: 32, semanticLabel: 'Trả lời'),
                )
              else
                delete,
            ],
          ),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.onPressed, required this.child, this.color, this.quiet = false});

  final VoidCallback onPressed;
  final Widget child;
  final Color? color;
  final bool quiet;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Padding(
      padding: const EdgeInsets.all(5),
      child: Material(
        color: quiet ? Colors.transparent : color ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: SizedBox(height: 60, child: Center(child: child)),
        ),
      ),
    ),
  );
}
