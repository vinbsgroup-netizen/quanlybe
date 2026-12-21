import FamilyControls
import Flutter
import SwiftUI
import UserNotifications

/// Cầu nối với lớp GuardBridge bên Dart.
@MainActor
final class GuardChannel {
  private let channel: FlutterMethodChannel
  private let play = PlayGuard()
  private let link = DeviceLink()

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "quanlybe/guard", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      Task { @MainActor in
        guard let self else { return }
        do {
          result(try await self.handle(call))
        } catch {
          result(FlutterError(code: "guard", message: Self.explain(error), details: nil))
        }
      }
    }
  }

  private func handle(_ call: FlutterMethodCall) async throws -> Any? {
    let arguments = call.arguments as? [String: Any] ?? [:]
    func text(_ key: String) -> String { arguments[key] as? String ?? "" }

    switch call.method {
    case "getStatus":
      return await status()
    case "configure":
      try play.configure(
        ready: arguments["ready"] as? Bool,
        guardSettings: arguments["guardSettings"] as? Bool
      )
      return nil
    case "link":
      try await link.link(server: text("server"), code: text("code"))
      applyConfig()
      return nil
    case "unlink":
      link.unlink()
      applyConfig()
      return nil
    case "sync":
      await sync()
      return nil
    case "recordQuestion":
      quizLog().ask(kind: text("kind"), text: text("text"), solution: text("solution"))
      await sync()
      return nil
    case "recordResult":
      quizLog().answer(
        kind: text("kind"),
        correct: arguments["correct"] as? Bool ?? false,
        given: arguments["given"] as? String
      )
      await sync()
      return nil
    case "grantSession":
      try play.grantSession()
      return nil
    case "openPermission":
      try await openPermission(call.arguments as? String)
      return nil
    case "pickApps":
      try await pickApps()
      return play.selectedCount
    default:
      return FlutterMethodNotImplemented
    }
  }

  private func status() async -> [String: Any] {
    let authorized = await isAuthorized()
    let log = quizLog()
    if authorized { play.restoreIfNeeded() }
    let config = link.config
    return [
      "linked": link.linked,
      "childName": config.name,
      "active": play.active,
      "locked": play.locked,
      "sessionMinutes": config.sessionMinutes,
      "requiredCount": config.requiredCount,
      "level": config.level,
      "kinds": config.kinds,
      "results": log.results,
      "guardSettings": play.guardSettings,
      "locksToday": play.locksToday,
      "permissions": [
        "screenTime": authorized,
        "apps": play.selectedCount > 0,
        "notifications": await notificationStatus() == .authorized,
      ],
    ]
  }

  // MARK: Tài khoản quản trị

  /// Gửi báo cáo rồi áp dụng những gì tài khoản quản trị vừa thay đổi. Trên iOS việc này chỉ chạy
  /// khi ứng dụng đang mở, vì hệ điều hành không cho ứng dụng chạy nền liên tục.
  private func sync() async {
    guard link.linked else { return }
    await link.sync(report: await report())
    applyConfig()
  }

  private func applyConfig() {
    let config = link.config
    // Chưa đếm được, ví dụ do thiếu quyền, thì restoreIfNeeded() sẽ thử lại sau.
    try? play.apply(
      activated: link.linked && config.active,
      sessionMinutes: config.sessionMinutes,
      grants: config.grants
    )
  }

  /// Báo cáo chỉ gồm số liệu của ngày hôm nay. iOS không cho biết bé đã chơi bao lâu.
  private func report() async -> [String: Any] {
    let authorized = await isAuthorized()
    let log = quizLog()
    return [
      "ready": play.ready && authorized && play.selectedCount > 0,
      "locked": play.locked,
      "locks": play.locksToday,
      "apps": [String](),
      "results": log.results,
      "questions": log.questions,
      "web_filter": play.active,
    ]
  }

  private func quizLog() -> QuizLog {
    play.rollDay()
    return QuizLog(day: play.day)
  }

  // MARK: Quyền

  private func isAuthorized() async -> Bool {
    let center = AuthorizationCenter.shared
    // Lúc ứng dụng vừa mở, hệ thống có thể chưa nạp xong nên tạm báo là chưa hỏi quyền.
    for _ in 0..<10 where play.ready && center.authorizationStatus == .notDetermined {
      try? await Task.sleep(nanoseconds: 100_000_000)
    }
    // Không so sánh với .approved, vì iOS mới có thêm những mức cho phép khác.
    let status = center.authorizationStatus
    return status != .notDetermined && status != .denied
  }

  private func openPermission(_ kind: String?) async throws {
    switch kind {
    case "screenTime":
      try await authorize()
    case "apps":
      try await pickApps()
    case "notifications":
      let center = UNUserNotificationCenter.current()
      if await notificationStatus() == .notDetermined {
        _ = try await center.requestAuthorization(options: [.alert, .sound])
      } else if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
        // Hệ thống chỉ hỏi một lần; bị từ chối rồi thì phải bật trong Cài đặt.
        _ = await UIApplication.shared.open(url)
      }
    default:
      break
    }
  }

  private func notificationStatus() async -> UNAuthorizationStatus {
    await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
  }

  private func authorize() async throws {
    let center = AuthorizationCenter.shared
    do {
      // Máy dùng tài khoản trẻ em trong Chia sẻ gia đình: bố mẹ duyệt, bé không tự tắt được.
      try await center.requestAuthorization(for: .child)
    } catch FamilyControlsError.authorizationCanceled {
      return
    } catch FamilyControlsError.networkError {
      throw FamilyControlsError.networkError
    } catch {
      // Máy dùng tài khoản thường: xác nhận bằng Face ID hoặc mật mã của máy.
      do {
        try await center.requestAuthorization(for: .individual)
      } catch FamilyControlsError.authorizationCanceled {
        return
      }
    }
  }

  private static func explain(_ error: Error) -> String {
    switch error {
    case let failure as LinkFailure:
      return failure.message
    case FamilyControlsError.networkError:
      return "Cần có mạng để cấp quyền này. Bố mẹ kết nối mạng rồi thử lại nhé."
    case FamilyControlsError.authenticationMethodUnavailable:
      return "Máy chưa đặt mật mã. Bố mẹ đặt mật mã trong Cài đặt rồi thử lại nhé."
    case FamilyControlsError.authorizationConflict:
      return "Máy đang có ứng dụng khác quản lý thời gian sử dụng. Tắt ứng dụng đó rồi thử lại nhé."
    case FamilyControlsError.invalidAccountType:
      return "Máy chưa đăng nhập tài khoản Apple. Bố mẹ đăng nhập trong Cài đặt rồi thử lại nhé."
    default:
      return "Chưa thực hiện được: \(error.localizedDescription)"
    }
  }

  // MARK: Chọn ứng dụng

  private func pickApps() async throws {
    // Chưa có quyền Thời gian sử dụng thì bảng chọn của Apple trống trơn.
    if !(await isAuthorized()) { try await authorize() }
    guard await isAuthorized(), let picked = await presentPicker() else { return }
    try play.select(picked)
  }

  private func presentPicker() async -> FamilyActivitySelection? {
    let windows = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }
    guard let root = windows.first?.rootViewController, root.presentedViewController == nil else {
      return nil
    }
    return await withCheckedContinuation { continuation in
      var closed = false
      let picker = AppPicker(selection: play.selection) { picked in
        // Bấm đúp vào nút lúc trang đang đóng không được trả kết quả hai lần.
        if closed { return }
        closed = true
        root.dismiss(animated: true)
        continuation.resume(returning: picked)
      }
      let page = UIHostingController(rootView: picker)
      // Bắt buộc đóng bằng nút, để luôn biết bố mẹ chọn xong hay bỏ qua.
      page.isModalInPresentation = true
      root.present(page, animated: true)
    }
  }
}

private struct AppPicker: View {
  @State var selection: FamilyActivitySelection
  let onClose: (FamilyActivitySelection?) -> Void

  var body: some View {
    NavigationStack {
      FamilyActivityPicker(selection: $selection)
        .navigationTitle("Chọn game và video")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button("Huỷ") { onClose(nil) }
          }
          ToolbarItem(placement: .confirmationAction) {
            Button("Xong") { onClose(selection) }
          }
        }
    }
  }
}
