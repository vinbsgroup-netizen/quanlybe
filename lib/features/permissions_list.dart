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
    reason: 'Để biết lúc nào bé chơi game, xem video. Tìm “VinBS Kids” trong danh sách rồi bật.',
    required: true,
  ),
  (
    key: 'overlay',
    title: 'Hiển thị trên ứng dụng khác',
    reason: 'Để che game, video khi hết giờ. Tìm “VinBS Kids” trong danh sách rồi bật.',
    required: true,
  ),
  (
    key: 'battery',
    title: 'Không giới hạn pin',
    reason: 'Để máy không tự tắt giám sát. Chọn “Tất cả ứng dụng”, tìm “VinBS Kids”, chọn không tối ưu.',
    required: false,
  ),
  (
    key: 'admin',
    title: 'Chống gỡ ứng dụng',
    reason: 'Bé không tự xoá được ứng dụng này. Bố mẹ tắt lại được bất cứ lúc nào.',
    required: false,
  ),
  // Hai mục dưới chỉ hiện khi máy đủ mới: phần native không báo thì bỏ qua.
  (
    key: 'webFilter',
    title: 'Chặn web người lớn',
    reason:
        'Chặn trang người lớn trên mọi trình duyệt. Google và YouTube chỉ hiện kết quả an toàn.',
    required: false,
  ),
  (
    key: 'screen',
    title: 'Cho bố mẹ xem màn hình',
    reason:
        'Bố mẹ xem được màn hình máy này từ máy của bố mẹ. Trong Hỗ trợ tiếp cận, chọn “VinBS Kids: '
        'cho bố mẹ xem màn hình” rồi bật.',
    required: false,
  ),
  (
    key: 'location',
    title: 'Vị trí',
    reason:
        'Cho bố mẹ xem bé đang ở đâu, chỉ khi bố mẹ mở trang “Vị trí”. Chọn “Cho phép mọi lúc”.',
    required: false,
  ),
];

/// Bộ lọc DNS miễn phí của CleanBrowsing. Trùng với WebFilter.SUGGESTED bên Kotlin.
const webFilterHost = 'family-filter-dns.cleanbrowsing.org';

/// Các mục chỉ có trên máy đủ mới.
const _optionalKeys = {'webFilter', 'screen'};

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
    if (key == 'screen' && !await _agreeToScreen()) return;
    if (key == 'location' &&
        !(state.status.permissions['location'] ?? false) &&
        !await _agreeToLocation()) {
      return;
    }
    if (key == 'webFilter') {
      if (!await _explainWebFilter()) return;
      await Clipboard.setData(const ClipboardData(text: webFilterHost));
    }
    try {
      await state.bridge.openPermission(key);
    } on PlatformException catch (error) {
      if (mounted) showGuardError(context, error);
    }
    // iOS hỏi ngay trong ứng dụng nên không có sự kiện quay lại để tự cập nhật.
    if (onIOS) await state.refresh();
  }

  /// Google yêu cầu nói rõ trước khi mở Hỗ trợ tiếp cận: dùng để làm gì, dữ liệu đi đâu.
  Future<bool> _agreeToScreen() async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Cho bố mẹ xem màn hình'),
          scrollable: true,
          content: const Text(
            'VinBS Kids dùng quyền Hỗ trợ tiếp cận để chụp màn hình máy này, chỉ khi bố mẹ đang mở '
            'trang “Xem màn hình” trên máy của bố mẹ. Ảnh được gửi qua máy chủ của VinBS Kids tới máy '
            'của bố mẹ và bị xoá khi bố mẹ đóng trang, chậm nhất sau 5 phút.\n\n'
            'Trong lúc bố mẹ xem, thông báo trên máy này ghi “Bố mẹ đang xem màn hình máy này”. Ứng dụng '
            'không dùng quyền này để đọc nội dung, điều khiển máy hay việc gì khác.\n\n'
            'Bố mẹ tắt lại được bất cứ lúc nào trong Hỗ trợ tiếp cận.',
            style: TextStyle(fontSize: 17),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Không đồng ý'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Đồng ý'),
            ),
          ],
        ),
      ) ??
      false;

  /// Google yêu cầu nói rõ trước khi xin quyền vị trí: thu thập gì, gửi đi đâu.
  Future<bool> _agreeToLocation() async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Vị trí'),
          scrollable: true,
          content: const Text(
            'VinBS Kids thu thập vị trí máy này để bố mẹ xem bé đang ở đâu, kể cả khi ứng dụng đã '
            'đóng hoặc không được dùng tới và màn hình đang tắt. Vị trí chỉ được lấy khi bố mẹ đang mở '
            'trang “Vị trí” trên máy của bố mẹ, và được gửi qua máy chủ của VinBS Kids tới máy của bố '
            'mẹ.\n\n'
            'Để vậy, ở bước sau chọn “Cho phép mọi lúc”. Trong lúc bố mẹ xem, thông báo trên máy này '
            'ghi “Bố mẹ đang xem vị trí máy này”.\n\n'
            'Bố mẹ tắt lại được bất cứ lúc nào trong Cài đặt.',
            style: TextStyle(fontSize: 17),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Không đồng ý'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Đồng ý'),
            ),
          ],
        ),
      ) ??
      false;

  /// Android không cho ứng dụng tự đặt DNS riêng tư, nên chỉ bố mẹ từng bước.
  Future<bool> _explainWebFilter() async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Chặn web người lớn'),
          scrollable: true,
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Dùng bộ lọc miễn phí của CleanBrowsing: chặn trang người lớn và trang vượt lọc trên '
                'mọi trình duyệt, Google và YouTube chỉ hiện kết quả an toàn.\n\n'
                '1. Bấm “Chép và mở Cài đặt”.\n'
                '2. Mở mục “DNS riêng tư” (Private DNS). Không thấy thì gõ “DNS” vào ô tìm kiếm của '
                'Cài đặt.\n'
                '3. Chọn “Tên máy chủ của nhà cung cấp DNS riêng tư”, dán tên dưới đây rồi bấm Lưu.',
                style: TextStyle(fontSize: 17),
              ),
              SizedBox(height: 12),
              SelectableText(
                webFilterHost,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 12),
              Text(
                'Bật thêm “Khoá phần Cài đặt của máy” để bé không tự tắt được. Nếu sau đó máy báo '
                'không có mạng, mạng đang dùng chặn DNS riêng tư: chọn lại “Tự động”.',
                style: TextStyle(fontSize: 15, color: Palette.muted),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Để sau'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Chép và mở Cài đặt'),
            ),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final granted = state.status.permissions;
    final permissions = [
      ...onIOS ? _iosPermissions : _androidPermissions,
      _notifications,
    ].where((p) => !_optionalKeys.contains(p.key) || granted.containsKey(p.key));
    return Column(
      children: [
        for (final p in permissions) ...[
          _PermissionTile(
            title: p.title,
            reason: p.reason,
            required: p.required,
            granted: granted[p.key] ?? false,
            actionLabel: switch (p.key) {
              'apps' => 'Chọn',
              'webFilter' => 'Cài đặt',
              'screen' => 'Bật',
              'location' => 'Cho phép',
              _ => 'Cấp quyền',
            },
            onGrant: () => _request(state, p.key),
          ),
          // Đã cấp vị trí nhưng chưa phải "mọi lúc": nhắc bật để xem được lúc màn hình tắt.
          if (p.key == 'location' &&
              granted['location'] == true &&
              granted['locationBackground'] == false)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => _request(state, 'location'),
                  child: const Text(
                    'Mới cho phép khi đang dùng. Mở Cài đặt > Quyền > Vị trí, chọn “Cho phép mọi '
                    'lúc” để xem được cả khi màn hình tắt.',
                    style: TextStyle(fontSize: 15),
                  ),
                ),
              ),
            ),
          // Bản tải từ máy chủ trên Android 13+: hệ thống khoá mục Hỗ trợ tiếp cận cho tới khi bố mẹ
          // cho phép trong trang thông tin của ứng dụng.
          if (p.key == 'screen' && granted[p.key] == false)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => _request(state, 'appDetails'),
                  child: const Text(
                    'Mục bị mờ, không bật được? Mở trang ứng dụng, bấm ⋮ và chọn cho phép cài đặt bị '
                    'hạn chế, rồi thử lại.',
                    style: TextStyle(fontSize: 15),
                  ),
                ),
              ),
            ),
        ],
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
              'Máy Xiaomi, Oppo, Vivo, Realme: vào Cài đặt > Ứng dụng > VinBS Kids, bật thêm '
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
