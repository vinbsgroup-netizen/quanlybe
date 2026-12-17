import 'package:flutter/material.dart';

import '../core/app_state.dart';
import 'apps_page.dart';
import 'permissions_list.dart';
import 'pin_pad.dart';
import 'recovery_code_view.dart';

enum _Step { pin, recovery, permissions }

/// Thiết lập lần đầu, do bố mẹ làm trên máy của bé sau khi đã liên kết.
class SetupPage extends StatefulWidget {
  const SetupPage({super.key});

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  _Step _step = _Step.pin;

  @override
  void initState() {
    super.initState();
    // Đóng ứng dụng giữa chừng sau khi đã có PIN thì làm tiếp, không bắt đặt PIN lại từ đầu.
    if (AppScope.read(context).pin.hasPin) _step = _Step.recovery;
  }

  void _go(_Step step) => setState(() => _step = step);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          LinearProgressIndicator(
            value: (_step.index + 1) / _Step.values.length,
            minHeight: 6,
            semanticsLabel: 'Tiến độ thiết lập',
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: switch (_step) {
                    _Step.pin => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: CreatePinPad(onCreated: () => _go(_Step.recovery)),
                    ),
                    _Step.recovery => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: RecoveryCodeView(onSaved: () => _go(_Step.permissions)),
                    ),
                    _Step.permissions => const _PermissionStep(),
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PermissionStep extends StatelessWidget {
  const _PermissionStep();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final ready = state.status.ready;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(
            'Cấp quyền cho ứng dụng',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          ),
        ),
        const PermissionsList(),
        if (ready)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: OutlinedButton(
              onPressed: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => const AppsPage())),
              child: const Text('Chọn ứng dụng bị tính giờ'),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: FilledButton(
            onPressed: ready ? state.finishSetup : null,
            child: Text(ready ? 'Hoàn tất' : 'Cấp quyền bắt buộc để tiếp tục'),
          ),
        ),
      ],
    );
  }
}
