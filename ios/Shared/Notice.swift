import UserNotifications

/// Thông báo gửi cho bé từ các extension. Chạm vào thì mở ứng dụng.
enum Notice {
  static func send(_ text: String, completion: @escaping () -> Void = {}) {
    let content = UNMutableNotificationContent()
    content.title = text
    content.sound = .default
    // Dùng chung một mã để thông báo mới thay thông báo cũ, không xếp chồng.
    let request = UNNotificationRequest(identifier: "play", content: content, trigger: nil)
    UNUserNotificationCenter.current().add(request) { _ in completion() }
  }
}
