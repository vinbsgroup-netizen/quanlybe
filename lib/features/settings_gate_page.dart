import 'package:flutter/material.dart';

import '../core/app_state.dart';
import 'pin_pad.dart';

/// Hiện khi bé mở phần Cài đặt của máy hoặc định gỡ ứng dụng.
class SettingsGatePage extends StatelessWidget {
  const SettingsGatePage({super.key});

  Future<void> _close(AppState state) async {
    await state.bridge.clearGate();
    await state.bridge.goHome();
    await state.refresh();
  }

  Future<void> _allow(AppState state) async {
    await state.bridge.allowSettings();
    await state.bridge.clearGate();
    await state.bridge.leave();
    await state.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close(state);
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  ParentPinPrompt(
                    title: 'Cài đặt máy cần bố mẹ mở',
                    onUnlocked: () => _allow(state),
                  ),
                  TextButton(
                    onPressed: () => _close(state),
                    child: const Text('Về màn hình chính'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
