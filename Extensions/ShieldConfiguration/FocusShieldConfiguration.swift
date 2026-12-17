import ManagedSettings
import ManagedSettingsUI
import UIKit

final class FocusShieldConfiguration: ShieldConfigurationDataSource {
    private func makeConfiguration() -> ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: .systemThinMaterial,
            backgroundColor: FoxArtwork.parchment,
            icon: FoxArtwork.image(),
            title: .init(text: "Ready to return to work?", color: FoxArtwork.forest),
            subtitle: .init(text: "You reached your chosen app-use budget. Take one small next step, or end this focus session if you want to rest.", color: .darkGray),
            primaryButtonLabel: .init(text: "Return to my task", color: .white),
            primaryButtonBackgroundColor: FoxArtwork.forest,
            secondaryButtonLabel: .init(text: "End focus and continue", color: FoxArtwork.forest)
        )
    }

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        makeConfiguration()
    }
    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        makeConfiguration()
    }
    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        makeConfiguration()
    }
    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        makeConfiguration()
    }
}
