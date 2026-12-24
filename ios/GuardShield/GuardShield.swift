import ManagedSettings
import ManagedSettingsUI
import UIKit

/// Nội dung màn che khi bé mở game hoặc video lúc đã hết giờ.
class GuardShield: ShieldConfigurationDataSource {
  override func configuration(shielding application: Application) -> ShieldConfiguration {
    timeIsUp
  }

  override func configuration(
    shielding application: Application, in category: ActivityCategory
  ) -> ShieldConfiguration {
    timeIsUp
  }

  override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
    timeIsUp
  }

  override func configuration(
    shielding webDomain: WebDomain, in category: ActivityCategory
  ) -> ShieldConfiguration {
    timeIsUp
  }

  private var timeIsUp: ShieldConfiguration {
    let forest = UIColor(red: 0x14 / 255, green: 0x52 / 255, blue: 0x3F / 255, alpha: 1)
    let sun = UIColor(red: 0xFF / 255, green: 0xC9 / 255, blue: 0x3C / 255, alpha: 1)
    let ink = UIColor(red: 0x17 / 255, green: 0x30 / 255, blue: 0x2A / 255, alpha: 1)
    return ShieldConfiguration(
      backgroundBlurStyle: nil,
      backgroundColor: forest,
      icon: UIImage(systemName: "star.fill")?.withTintColor(sun, renderingMode: .alwaysOriginal),
      title: ShieldConfiguration.Label(text: "Hết giờ chơi rồi!", color: .white),
      subtitle: ShieldConfiguration.Label(
        text: "Mở ứng dụng VinBS Kids, làm bài tập xong là được chơi tiếp.", color: .white),
      primaryButtonLabel: ShieldConfiguration.Label(text: "Làm bài tập", color: ink),
      primaryButtonBackgroundColor: sun,
      secondaryButtonLabel: nil
    )
  }
}
