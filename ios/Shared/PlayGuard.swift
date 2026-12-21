import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings

/// Trạng thái giám sát, dùng chung giữa ứng dụng và extension GuardMonitor qua App Group.
///
/// iOS không cho ứng dụng chạy nền để tự đếm giờ như bản Android. Hệ điều hành đếm giúp: đặt mốc
/// "đã dùng các ứng dụng này N phút", tới mốc thì hệ thống gọi GuardMonitor, kể cả khi ứng dụng tắt.
struct PlayGuard {
  static let limitEvent = DeviceActivityEvent.Name("limit")
  static let warningEvent = DeviceActivityEvent.Name("warning")

  private static let activity = DeviceActivityName("play")

  private let defaults = UserDefaults(suiteName: "group.com.vinbs.quanlybe")!
  private let restrictions = ManagedSettingsStore(named: ManagedSettingsStore.Name("play"))
  private let center = DeviceActivityCenter()

  // MARK: Cài đặt

  /// Bố mẹ đã đặt PIN và cấp quyền xong trên máy này.
  private(set) var ready: Bool {
    get { defaults.bool(forKey: "ready") }
    nonmutating set { defaults.set(newValue, forKey: "ready") }
  }

  /// Tài khoản quản trị đã kích hoạt tài khoản con gắn với máy này.
  private(set) var activated: Bool {
    get { defaults.bool(forKey: "activated") }
    nonmutating set { defaults.set(newValue, forKey: "activated") }
  }

  /// Chưa đủ hai điều trên thì không đếm giờ và không khoá gì cả.
  var active: Bool { ready && activated }

  private var appliedGrants: Int {
    get { defaults.integer(forKey: "appliedGrants") }
    nonmutating set { defaults.set(newValue, forKey: "appliedGrants") }
  }

  private(set) var sessionMinutes: Int {
    get { defaults.object(forKey: "sessionMinutes") as? Int ?? 15 }
    nonmutating set { defaults.set(newValue, forKey: "sessionMinutes") }
  }

  /// Không cho xoá ứng dụng và không cho chỉnh đồng hồ, hai cách dễ nhất để bé thoát giám sát.
  private(set) var guardSettings: Bool {
    get { defaults.object(forKey: "guardSettings") as? Bool ?? true }
    nonmutating set { defaults.set(newValue, forKey: "guardSettings") }
  }

  /// Ứng dụng, nhóm ứng dụng và trang web bị tính giờ. Apple chỉ đưa mã ẩn danh, không có tên.
  private(set) var selection: FamilyActivitySelection {
    get {
      guard let data = defaults.data(forKey: "selection"),
        let saved = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
      else { return FamilyActivitySelection() }
      return saved
    }
    nonmutating set { defaults.set(try? JSONEncoder().encode(newValue), forKey: "selection") }
  }

  var selectedCount: Int {
    let picked = selection
    return picked.applicationTokens.count + picked.categoryTokens.count
      + picked.webDomainTokens.count
  }

  func configure(ready: Bool?, guardSettings: Bool?) throws {
    if let guardSettings { self.guardSettings = guardSettings }
    updateProtection()
    guard let ready, ready != self.ready else { return }
    self.ready = ready
    try restart()
  }

  /// Áp dụng những gì tài khoản quản trị vừa cài đặt. Đếm lại giờ chỉ khi có thay đổi, vì mỗi lần
  /// đếm lại là bé có thêm một lượt chơi.
  func apply(activated: Bool, sessionMinutes: Int, grants: Int) throws {
    // Vừa được kích hoạt, hoặc bố mẹ vừa cho chơi thêm: bé có một lượt chơi mới.
    let refill = (activated && !self.activated) || grants != appliedGrants
    let changed = activated != self.activated || sessionMinutes != self.sessionMinutes
    self.activated = activated
    self.sessionMinutes = sessionMinutes
    appliedGrants = grants
    if refill { locked = false }
    if refill || changed { try restart() }
  }

  func select(_ selection: FamilyActivitySelection) throws {
    self.selection = selection
    try restart()
  }

  // MARK: Khoá và mở khoá

  private(set) var locked: Bool {
    get { active && defaults.bool(forKey: "locked") }
    nonmutating set { defaults.set(newValue, forKey: "locked") }
  }

  private(set) var locksToday: Int {
    get { defaults.integer(forKey: "locks") }
    nonmutating set { defaults.set(newValue, forKey: "locks") }
  }

  func lock() {
    guard active, !locked else { return }
    locked = true
    locksToday += 1
    updateShield()
  }

  /// Ngày đang tính, bằng số ngày kể từ 1970.
  var day: Int { defaults.integer(forKey: "day") }

  func grantSession() throws {
    locked = false
    try restart()
  }

  /// Sang ngày mới thì được lượt chơi mới. Chỉ chấp nhận ngày tăng lên, để việc chỉnh lùi đồng hồ
  /// rồi chỉnh lại không sinh thêm giờ chơi.
  func rollDay() {
    let now = Date()
    let localSeconds = now.timeIntervalSince1970 + Double(TimeZone.current.secondsFromGMT(for: now))
    let today = Int(localSeconds / 86_400)
    guard today > day else { return }
    defaults.set(today, forKey: "day")
    locksToday = 0
    locked = false
    updateShield()
  }

  // MARK: Làm việc với hệ điều hành

  /// Dựng lại giám sát nếu hệ thống đã bỏ mất, ví dụ sau khi quyền bị tắt rồi bật lại.
  func restoreIfNeeded() {
    guard active, !center.activities.contains(Self.activity) else { return }
    try? restart()
  }

  /// Áp dụng cài đặt đang lưu và đếm lại giờ chơi từ đầu.
  private func restart() throws {
    updateProtection()
    updateShield()
    center.stopMonitoring([Self.activity])
    // Danh sách rỗng bị hệ thống hiểu là "mọi ứng dụng", nên chưa chọn gì thì không đếm.
    guard active, selectedCount > 0 else { return }
    try center.startMonitoring(
      Self.activity,
      during: DeviceActivitySchedule(
        intervalStart: DateComponents(hour: 0, minute: 0, second: 0),
        intervalEnd: DateComponents(hour: 23, minute: 59, second: 59),
        repeats: true,
        warningTime: nil
      ),
      events: [
        Self.limitEvent: event(afterMinutes: sessionMinutes),
        Self.warningEvent: event(afterMinutes: sessionMinutes - 1),
      ]
    )
  }

  private func event(afterMinutes minutes: Int) -> DeviceActivityEvent {
    let picked = selection
    return DeviceActivityEvent(
      applications: picked.applicationTokens,
      categories: picked.categoryTokens,
      webDomains: picked.webDomainTokens,
      threshold: DateComponents(hour: minutes / 60, minute: minutes % 60),
      // Giờ đã chơi trước khi làm bài không được tính vào lượt mới, nếu không sẽ khoá lại ngay.
      includesPastActivity: false
    )
  }

  private func updateShield() {
    guard locked else {
      restrictions.shield.applications = nil
      restrictions.shield.applicationCategories = nil
      restrictions.shield.webDomains = nil
      restrictions.shield.webDomainCategories = nil
      return
    }
    let picked = selection
    restrictions.shield.applications = picked.applicationTokens
    restrictions.shield.applicationCategories = .specific(picked.categoryTokens, except: [])
    restrictions.shield.webDomains = picked.webDomainTokens
    restrictions.shield.webDomainCategories = .specific(picked.categoryTokens, except: [])
  }

  private func updateProtection() {
    let protected: Bool? = active && guardSettings ? true : nil
    restrictions.application.denyAppRemoval = protected
    restrictions.dateAndTime.requireAutomaticDateAndTime = protected
    // Bộ lọc web người lớn có sẵn của Apple, áp dụng cho Safari và các ứng dụng dùng WebKit.
    restrictions.webContent.blockedByFilter = active ? .auto() : nil
  }
}
