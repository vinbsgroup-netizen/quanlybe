import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_state.dart';
import '../core/pin_store.dart';
import '../theme.dart';
import 'number_keys.dart';

/// Ô nhập PIN tự gửi khi đủ số. [onComplete] trả về câu báo lỗi, hoặc null nếu hợp lệ.
class PinPad extends StatefulWidget {
  const PinPad({super.key, required this.title, required this.onComplete, this.subtitle});

  final String title;
  final String? subtitle;
  final Future<String?> Function(String pin) onComplete;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _pin = '';
  String? _error;
  bool _busy = false;

  Future<void> _press(String digit) async {
    if (_busy || _pin.length >= PinStore.pinLength) return;
    setState(() {
      _pin += digit;
      _error = null;
    });
    if (_pin.length < PinStore.pinLength) return;
    _busy = true;
    final error = await widget.onComplete(_pin);
    _busy = false;
    if (!mounted) return;
    if (error != null) HapticFeedback.heavyImpact();
    setState(() {
      _pin = '';
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final message = _error ?? widget.subtitle ?? '';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: _error == null ? Palette.muted : Palette.coral),
          ),
        ),
        const SizedBox(height: 24),
        Semantics(
          label: 'Đã nhập ${_pin.length} trên ${PinStore.pinLength} số',
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < PinStore.pinLength; i++)
                Container(
                  width: 18,
                  height: 18,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < _pin.length ? Palette.forest : null,
                    border: Border.all(color: Palette.forest, width: 2),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        NumberKeys(
          onDigit: _press,
          onDelete: () => setState(() {
            if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
          }),
        ),
      ],
    );
  }
}

/// Hỏi PIN bố mẹ, kèm lối dùng mã khôi phục khi quên.
class ParentPinPrompt extends StatelessWidget {
  const ParentPinPrompt({super.key, required this.title, required this.onUnlocked});

  final String title;
  final VoidCallback onUnlocked;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      PinPad(
        title: title,
        subtitle: 'Nhập mã PIN của bố mẹ',
        onComplete: (pin) async {
          final store = AppScope.read(context).pin;
          if (await store.checkPin(pin)) {
            onUnlocked();
            return null;
          }
          final wait = store.lockedFor;
          return wait > Duration.zero
              ? 'Sai nhiều lần. Thử lại sau ${(wait.inSeconds / 60).ceil()} phút.'
              : 'Mã PIN chưa đúng. Thử lại nhé.';
        },
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () async {
          final recovered = await Navigator.of(context)
              .push<bool>(MaterialPageRoute(builder: (_) => const RecoverPinPage()));
          if (recovered ?? false) onUnlocked();
        },
        child: const Text('Quên mã PIN'),
      ),
    ],
  );
}

/// Đặt PIN mới: nhập hai lần cho khớp.
class CreatePinPad extends StatefulWidget {
  const CreatePinPad({super.key, required this.onCreated});

  final VoidCallback onCreated;

  @override
  State<CreatePinPad> createState() => _CreatePinPadState();
}

class _CreatePinPadState extends State<CreatePinPad> {
  String? _first;
  bool _mismatch = false;

  @override
  Widget build(BuildContext context) => _first == null
      ? PinPad(
          key: const ValueKey('first'),
          title: 'Tạo mã PIN cho bố mẹ',
          subtitle: _mismatch
              ? 'Hai lần nhập không khớp. Chọn lại 4 số nhé.'
              : 'Chọn 4 số bé không đoán được',
          onComplete: (pin) async {
            setState(() => _first = pin);
            return null;
          },
        )
      : PinPad(
          key: const ValueKey('second'),
          title: 'Nhập lại mã PIN',
          subtitle: 'Nhập lại đúng 4 số vừa chọn',
          onComplete: (pin) async {
            if (pin != _first) {
              setState(() {
                _first = null;
                _mismatch = true;
              });
              return null;
            }
            await AppScope.read(context).pin.setPin(pin);
            widget.onCreated();
            return null;
          },
        );
}

class RecoverPinPage extends StatefulWidget {
  const RecoverPinPage({super.key});

  @override
  State<RecoverPinPage> createState() => _RecoverPinPageState();
}

class _RecoverPinPageState extends State<RecoverPinPage> {
  final _code = TextEditingController();
  bool _accepted = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final store = AppScope.read(context).pin;
    final ok = await store.checkRecoveryCode(_code.text);
    if (!mounted) return;
    final wait = store.lockedFor;
    setState(() {
      _accepted = ok;
      _error = wait > Duration.zero
          ? 'Sai nhiều lần. Thử lại sau ${(wait.inSeconds / 60).ceil()} phút.'
          : 'Mã khôi phục chưa đúng. Kiểm tra lại 8 ký tự.';
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Khôi phục mã PIN')),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: _accepted
                ? CreatePinPad(onCreated: () => Navigator.of(context).pop(true))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Nhập mã khôi phục 8 ký tự đã ghi lại lúc cài đặt lần đầu.',
                        style: TextStyle(fontSize: 18),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _code,
                        autofocus: true,
                        textCapitalization: TextCapitalization.characters,
                        autocorrect: false,
                        style: const TextStyle(fontSize: 24, letterSpacing: 3),
                        decoration: InputDecoration(
                          border: const OutlineInputBorder(),
                          labelText: 'Mã khôi phục',
                          errorText: _error,
                        ),
                        onSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(onPressed: _submit, child: const Text('Đặt lại mã PIN')),
                    ],
                  ),
          ),
        ),
      ),
    ),
  );
}
