import DeviceActivity

/// Hệ thống gọi extension này khi bé chơi tới mốc thời gian, hoặc khi sang ngày mới.
class GuardMonitor: DeviceActivityMonitor {
  // Cũng được gọi ngay khi bắt đầu đếm lại giữa ngày, nên việc có sang ngày mới hay chưa do
  // rollDay() tự kiểm tra.
  override func intervalDidStart(for activity: DeviceActivityName) {
    super.intervalDidStart(for: activity)
    PlayGuard().rollDay()
  }

  override func eventDidReachThreshold(
    _ event: DeviceActivityEvent.Name, activity: DeviceActivityName
  ) {
    super.eventDidReachThreshold(event, activity: activity)
    switch event {
    case PlayGuard.limitEvent:
      PlayGuard().lock()
    case PlayGuard.warningEvent:
      Notice.send("Còn 1 phút nữa là hết giờ chơi nhé!")
    default:
      break
    }
  }
}
