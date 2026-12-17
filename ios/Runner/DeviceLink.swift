import Foundation

/// Những gì tài khoản quản trị cài đặt cho tài khoản con này.
struct LinkConfig: Codable {
  var name = ""
  var active = false
  var sessionMinutes = 15
  var requiredCount = 3
  var level = "grade1"
  var kinds: [String] = []
  /// Tăng thêm một mỗi lần bố mẹ bấm cho chơi thêm.
  var grants = 0
}

struct LinkFailure: Error {
  let message: String

  static let offline = LinkFailure(
    message: "Không kết nối được máy chủ. Kiểm tra mạng rồi thử lại nhé.")
}

/// Liên kết giữa máy này và một tài khoản con trên máy chủ. Bản cấu hình gần nhất được giữ lại trên
/// máy, nên mất mạng thì giám sát vẫn chạy như lần đồng bộ cuối.
@MainActor
final class DeviceLink {
  private let defaults = UserDefaults.standard
  private var syncing = false

  private(set) var config: LinkConfig {
    get {
      guard let data = defaults.data(forKey: "link.config"),
        let saved = try? JSONDecoder().decode(LinkConfig.self, from: data)
      else { return LinkConfig() }
      return saved
    }
    set { defaults.set(try? JSONEncoder().encode(newValue), forKey: "link.config") }
  }

  var linked: Bool { token != nil }

  private var token: String? { defaults.string(forKey: "link.token") }
  private var server: String { defaults.string(forKey: "link.server") ?? "" }

  func link(server: String, code: String) async throws {
    let answer = await send(
      "POST", "/device/link", to: server, token: nil, body: ["code": code, "platform": "ios"])
    guard let answer else { throw LinkFailure.offline }
    guard answer.status == 200, let token = answer.reply.token, let child = answer.reply.child else {
      throw answer.reply.message.map { LinkFailure(message: $0) } ?? LinkFailure.offline
    }
    defaults.set(server, forKey: "link.server")
    defaults.set(token, forKey: "link.token")
    config = child
  }

  /// Gửi báo cáo và nhận cấu hình mới. Không tới được máy chủ thì giữ nguyên cấu hình cũ.
  func sync(report: [String: Any]) async {
    guard let token, !syncing else { return }
    syncing = true
    let answer = await send("POST", "/device/sync", to: server, token: token, body: report)
    syncing = false
    // Trong lúc chờ mạng, máy có thể đã được gỡ hoặc liên kết sang tài khoản khác.
    guard let answer, token == self.token else { return }
    if answer.status == 200, let child = answer.reply.child { config = child }
    // Chỉ tin khi chính máy chủ nói vậy, không phải trang đăng nhập Wi-Fi nào đó.
    if answer.status == 401, answer.reply.code == "unlinked" { forget() }
  }

  func unlink() {
    guard let token else { return }
    let server = self.server
    forget()
    Task { _ = await send("DELETE", "/device", to: server, token: token, body: nil) }
  }

  private func forget() {
    for key in ["link.server", "link.token", "link.config"] { defaults.removeObject(forKey: key) }
  }

  private struct Reply: Decodable {
    var token: String?
    var child: LinkConfig?
    var message: String?
    var code: String?
  }

  /// Trả về nil nếu không tới được máy chủ.
  private func send(
    _ method: String, _ path: String, to server: String, token: String?, body: [String: Any]?
  ) async -> (status: Int, reply: Reply)? {
    guard let url = URL(string: "\(server)/api\(path)") else { return nil }
    var request = URLRequest(url: url, timeoutInterval: 10)
    request.httpMethod = method
    request.setValue("application/json", forHTTPHeaderField: "Accept")
    if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
    if let body {
      request.setValue("application/json", forHTTPHeaderField: "Content-Type")
      request.httpBody = try? JSONSerialization.data(withJSONObject: body)
    }
    guard let (data, response) = try? await URLSession.shared.data(for: request),
      let status = (response as? HTTPURLResponse)?.statusCode
    else { return nil }
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    return (status, (try? decoder.decode(Reply.self, from: data)) ?? Reply())
  }
}
