import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_state.dart';
import '../core/guard_bridge.dart';
import '../core/voice.dart';
import '../theme.dart';

typedef _Permission = ({String key, String title, String reason, bool required});

const _androidPermissions = <_Permission>[
  (
    key: 'usage',
    title: 'Xem ứng dụng đang dùng',
    reason: 'Để biết lúc nào bé chơi game, xem video. Tìm “Quản Lý Bé” trong danh sách rồi bật.',
    required: true,
  ),
  (
    key: 'overlay',
    title: 'Hiển thị trên ứng dụng khác',
    reason: 'Để che game, video khi hết giờ. Tìm “Quản Lý Bé” trong danh sách rồi bật.',
    required: true,
  ),
  (
    key: 'battery',
    title: 'Không giới hạn pin',
    reason: 'Để máy không tự tắt giám sát. Chọn “Tất cả ứng dụng”, tìm “Quản Lý Bé”, chọn không tối ưu.',
    required: false,
  ),
  (
    key: 'admin',
    title: 'Chống gỡ ứng dụng',
    reason: 'Bé không tự xoá được ứng dụng này. Bố mẹ tắt lại được bất cứ lúc nào.',
    required: false,
  ),
];

const _iosPermissions = <_Permission>[
  (
    key: 'screenTime',
    title: 'Thời gian sử dụng',
    reason:
        'Để tính giờ và che game, video khi hết giờ. Nên dùng tài khoản trẻ em trong Chia sẻ gia '
        'đình; với tài khoản thường, bé biết mật mã máy có thể tự tắt.',
    required: true,
  ),
  (
    key: 'apps',
    title: 'Chọn game và video',
    reason:
        'Chọn nhóm “Trò chơi” và “Giải trí”, hoặc từng ứng dụng. Chỉ những mục này bị tính giờ.',
    required: true,
  ),
];

const _notifications = (
  key: 'notifications',
  title: 'Thông báo',
  reason: 'Để bé thấy còn bao nhiêu phút và biết lúc nào cần làm bài.',
  required: false,
);

/// Báo cho bố mẹ lý do phần native không làm được, ví dụ máy chưa đặt mật mã.
void showGuardError(BuildContext context, PlatformException error) => ScaffoldMessenger.of(context)
    .showSnackBar(SnackBar(content: Text(error.message ?? 'Chưa thực hiện được. Thử lại nhé.')));

/// Danh sách quyền cần cấp, kèm lý do và trạng thái hiện tại.
class PermissionsList extends StatefulWidget {
  const PermissionsList({super.key});

  @override
  State<PermissionsList> createState() => _PermissionsListState();
}

class _PermissionsListState extends State<PermissionsList> {
  bool? _microphone;

  Future<void> _askMicrophone() async {
    final granted = await Voice().prepareHearing();
    if (mounted) setState(() => _microphone = granted);
  }

  Future<void> _request(AppState state, String key) async {
    try {
      await state.bridge.openPermission(key);
    } on PlatformException catch (error) {
      if (mounted) showGuardError(context, error);
    }
    // iOS hỏi ngay trong ứng dụng nên không có sự kiện quay lại để tự cập nhật.
    if (onIOS) await state.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final permissions = [...onIOS ? _iosPermissions : _androidPermissions, _notifications];
    return Column(
      children: [
        for (final p in permissions)
          _PermissionTile(
            title: p.title,
            reason: p.reason,
            required: p.required,
            granted: state.status.permissions[p.key] ?? false,
            actionLabel: p.key == 'apps' ? 'Chọn' : 'Cấp quyền',
            onGrant: () => _request(state, p.key),
          ),
        _PermissionTile(
          title: 'Micro',
          reason: _microphone == false
              ? 'Máy chưa nghe được giọng nói. Bài đọc sẽ chuyển sang dạng chọn đáp án.'
              : 'Để nghe bé đọc số, đọc chữ. Không cấp thì bé làm dạng chọn đáp án.',
          required: false,
          granted: _microphone ?? false,
          actionLabel: 'Kiểm tra',
          onGrant: _askMicrophone,
        ),
        if (!onIOS)
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Text(
              'Máy Xiaomi, Oppo, Vivo, Realme: vào Cài đặt > Ứng dụng > Quản Lý Bé, bật thêm '
              '“Tự khởi chạy” và “Mở cửa sổ khi chạy nền”. Thiếu hai mục này máy có thể tự tắt '
              'giám sát.',
              style: TextStyle(fontSize: 15, color: Palette.muted),
            ),
          ),
      ],
    );
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.title,
    required this.reason,
    required this.required,
    required this.granted,
    required this.onGrant,
    this.actionLabel = 'Cấp quyền',
  });

  final String title;
  final String reason;
  final bool required;
  final bool granted;
  final VoidCallback onGrant;
  final String actionLabel;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                required ? '$title (bắt buộc)' : title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              Text(reason, style: const TextStyle(fontSize: 15, color: Palette.muted)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        if (granted)
          const Icon(
            Icons.check_circle_rounded,
            color: Palette.leaf,
            size: 32,
            semanticLabel: 'Đã cấp',
          )
        else
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(64, 48),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              textStyle: const TextStyle(
                fontFamily: readingFont,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: onGrant,
            child: Text(actionLabel),
          ),
      ],
    ),
  );
}
