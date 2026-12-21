import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/server.dart';

/// Chính sách quyền riêng tư nằm trên máy chủ. Google Play yêu cầu ứng dụng có đường dẫn tới trang này.
final privacyPolicyUrl = Uri.parse('$serverUrl/chinh-sach-quyen-rieng-tu');

Future<void> openPrivacyPolicy() =>
    launchUrl(privacyPolicyUrl, mode: LaunchMode.externalApplication);

class PrivacyPolicyButton extends StatelessWidget {
  const PrivacyPolicyButton({super.key});

  @override
  Widget build(BuildContext context) => const TextButton(
    onPressed: openPrivacyPolicy,
    child: Text('Chính sách quyền riêng tư', style: TextStyle(fontSize: 15)),
  );
}
