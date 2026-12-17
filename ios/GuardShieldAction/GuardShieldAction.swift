import ManagedSettings

/// Xử lý khi bé bấm "Làm bài tập" trên màn che.
class GuardShieldAction: ShieldActionDelegate {
  override func handle(
    action: ShieldAction, for application: ApplicationToken,
    completionHandler: @escaping (ShieldActionResponse) -> Void
  ) {
    openExercises(completionHandler)
  }

  override func handle(
    action: ShieldAction, for webDomain: WebDomainToken,
    completionHandler: @escaping (ShieldActionResponse) -> Void
  ) {
    openExercises(completionHandler)
  }

  override func handle(
    action: ShieldAction, for category: ActivityCategoryToken,
    completionHandler: @escaping (ShieldActionResponse) -> Void
  ) {
    openExercises(completionHandler)
  }

  private func openExercises(_ respond: @escaping (ShieldActionResponse) -> Void) {
    if #available(iOS 26.5, *) {
      respond(.openParentalControlsApp)
    } else {
      // Trước iOS 26.5, màn che không được phép mở ứng dụng. Đóng trò chơi và gửi thông báo để bé
      // chạm vào.
      Notice.send("Chạm vào đây để làm bài tập") { respond(.close) }
    }
  }
}
