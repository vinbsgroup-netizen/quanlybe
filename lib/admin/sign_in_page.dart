import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../features/privacy_link.dart';
import '../theme.dart';
import 'admin_state.dart';

/// Đăng nhập hoặc tạo tài khoản quản trị.
class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  late final AdminState _admin = AppScope.read(context).admin;
  late final _email = TextEditingController(text: _admin.email);
  final _password = TextEditingController();
  late bool _newAccount = _admin.email.isEmpty;
  bool _hidden = true;
  bool _busy = false;

  /// Hiện nút Google khi máy chủ đã bật. Chỉ trên Android: Apple bắt ứng dụng có đăng nhập Google phải
  /// có thêm “Đăng nhập bằng Apple”.
  bool _google = false;

  /// Lúc đầu là lý do vừa bị đăng xuất, nếu có.
  late String? _error = _admin.problem;

  @override
  void initState() {
    super.initState();
    if (defaultTargetPlatform == TargetPlatform.android) {
      _admin.googleAvailable().then((available) {
        if (available && mounted) setState(() => _google = true);
      });
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _withGoogle() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _admin.signInWithGoogle();
    } on AdminException catch (error) {
      _error = error.message;
    }
    if (mounted) setState(() => _busy = false);
  }

  String? _problem(String email, String password) {
    if (!email.contains('@')) return 'Nhập địa chỉ email nhé.';
    if (password.isEmpty) return 'Nhập mật khẩu nhé.';
    if (_newAccount && password.length < 8) return 'Mật khẩu cần ít nhất 8 ký tự.';
    return null;
  }

  Future<void> _submit() async {
    if (_busy) return;
    final (email, password) = (_email.text.trim(), _password.text);
    final problem = _problem(email, password);
    setState(() {
      _error = problem;
      _busy = problem == null;
    });
    if (problem != null) return;
    try {
      await _admin.signIn(email: email, password: password, newAccount: _newAccount);
    } on AdminException catch (error) {
      _error = error.message;
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _forgot() => showDialog<void>(
    context: context,
    builder: (_) => _ForgotPasswordDialog(admin: _admin, email: _email.text.trim()),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(alignment: Alignment.centerLeft, child: AppLogo(size: 60)),
                  const SizedBox(height: 24),
                  Text(
                    _newAccount ? 'Tạo tài khoản quản trị' : 'Đăng nhập tài khoản quản trị',
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Tài khoản này giám sát các tài khoản con và quyết định khi nào bật giám sát '
                    'trên máy của bé.',
                    style: TextStyle(fontSize: 16, height: 1.5, color: Palette.muted),
                  ),
                  const SizedBox(height: 28),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    style: const TextStyle(fontSize: 18),
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Email',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _password,
                    obscureText: _hidden,
                    autofillHints: [
                      _newAccount ? AutofillHints.newPassword : AutofillHints.password,
                    ],
                    style: const TextStyle(fontSize: 18),
                    decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      labelText: 'Mật khẩu',
                      helperText: _newAccount ? 'Ít nhất 8 ký tự.' : null,
                      helperMaxLines: 2,
                      errorText: _error,
                      errorMaxLines: 3,
                      suffixIcon: IconButton(
                        tooltip: _hidden ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                        onPressed: () => setState(() => _hidden = !_hidden),
                        icon: Icon(
                          _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: Text(switch (_newAccount) {
                      _ when _busy => 'Đang gửi…',
                      true => 'Tạo tài khoản',
                      false => 'Đăng nhập',
                    }),
                  ),
                  if (!_newAccount)
                    TextButton(
                      onPressed: _busy ? null : _forgot,
                      child: const Text('Quên mật khẩu?', style: TextStyle(fontSize: 16)),
                    ),
                  if (_google) ...[
                    const SizedBox(height: 10),
                    const Row(
                      children: [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text('hoặc', style: TextStyle(color: Palette.muted)),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _GoogleButton(onPressed: _busy ? null : _withGoogle),
                  ],
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            _newAccount = !_newAccount;
                            _error = null;
                          }),
                    child: Text(
                      _newAccount ? 'Tôi đã có tài khoản' : 'Tạo tài khoản mới',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                  const PrivacyPolicyButton(),
                  TextButton(
                    onPressed: _busy ? null : () => AppScope.read(context).setRole(null),
                    child: const Text(
                      'Đây không phải máy của bố mẹ',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Nút theo hướng dẫn “Sign in with Google” của Google: nền trắng, viền xám, logo G chính thức.
class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: const Color(0xFF1F1F1F),
      side: const BorderSide(color: Color(0xFF747775)),
    ),
    icon: Image.asset('assets/images/google-g.png', width: 22, height: 22),
    label: const Text('Tiếp tục với Google'),
  );
}

/// Nhập email để máy chủ gửi thư có đường dẫn đặt mật khẩu mới. Bố mẹ đặt mật khẩu trên trang web
/// mở từ thư, rồi quay lại đăng nhập.
class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({required this.admin, required this.email});

  final AdminState admin;
  final String email;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  late final _email = TextEditingController(text: widget.email);
  bool _busy = false;
  String? _error;

  /// Lời nhắn của máy chủ sau khi gửi thư.
  String? _sent;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'Nhập địa chỉ email nhé.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final message = await widget.admin.requestPasswordReset(email);
      if (mounted) setState(() => _sent = message);
    } on AdminException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Quên mật khẩu'),
    content: _sent != null
        ? Text('$_sent\n\nBấm đường dẫn trong thư để đặt mật khẩu mới, rồi quay lại đây đăng nhập.')
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Nhập email của tài khoản quản trị. VinBS Kids gửi tới email đó một thư có '
                'đường dẫn để đặt mật khẩu mới.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                autofocus: widget.email.isEmpty,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  labelText: 'Email',
                  errorText: _error,
                  errorMaxLines: 3,
                ),
                onSubmitted: (_) => _send(),
              ),
            ],
          ),
    actions: _sent != null
        ? [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Xong'))]
        : [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Để sau')),
            TextButton(
              onPressed: _busy ? null : _send,
              child: Text(_busy ? 'Đang gửi…' : 'Gửi thư'),
            ),
          ],
  );
}
