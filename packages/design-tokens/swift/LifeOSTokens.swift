// GENERATED FILE — do not edit by hand.
// Source: packages/design-tokens/tokens.json
// Regenerate: dart run packages/design-tokens/generate_swift.dart
import SwiftUI

/// Doc 01 §3 "Obsidian Sanctuary + Dawn Gold" design tokens for the
/// native SwiftUI surfaces: WidgetKit, Dynamic Island Live Activity and
/// the Focus Shield extension (Doc 01 §7, Doc 07 §1.7).
enum LifeOSTokens {
    static let surfacesCanvasDark = Color(hex: 0x0B0D12)
    static let surfacesCanvasLight = Color(hex: 0xF7F6F2)
    static let surfacesSurfaceDark = Color(hex: 0x131722)
    static let surfacesSurfaceLight = Color(hex: 0xFFFFFF)
    static let surfacesElevatedDark = Color(hex: 0x1B2130)
    static let surfacesElevatedLight = Color(hex: 0xEFECE4)
    static let surfacesBorderSubtleDark = Color(hex: 0x262E42)
    static let surfacesBorderSubtleLight = Color(hex: 0xE2DDD2)
    static let textPrimaryDark = Color(hex: 0xF4F6FA)
    static let textPrimaryLight = Color(hex: 0x12151C)
    static let textSecondaryDark = Color(hex: 0x94A0B8)
    static let textSecondaryLight = Color(hex: 0x566075)
    static let textMutedDark = Color(hex: 0x5A657D)
    static let textMutedLight = Color(hex: 0x8E97A8)
    static let textOnAccentDark = Color(hex: 0x17181C)
    static let textOnAccentLight = Color(hex: 0x17181C)
    static let pillarHighlight = Color(hex: 0xF5B041)
    static let pillarSpiritual = Color(hex: 0x2DD4BF)
    static let pillarHealth = Color(hex: 0x34D399)
    static let pillarFinance = Color(hex: 0x60A5FA)
    static let pillarFamily = Color(hex: 0xF472B6)
    static let pillarKnowledge = Color(hex: 0xA78BFA)
    static let statusUrgent = Color(hex: 0xF87171)
    static let statusWarning = Color(hex: 0xFB923C)
    static let statusPositive = Color(hex: 0x34D399)
    static let spaceUnit: CGFloat = 8.0
    static let spaceXs: CGFloat = 8.0
    static let spaceSm: CGFloat = 16.0
    static let spaceMd: CGFloat = 24.0
    static let spaceLg: CGFloat = 32.0
    static let spaceXl: CGFloat = 48.0
    static let spaceTouchTarget: CGFloat = 48.0
    static let radiusCardIos: CGFloat = 16.0
    static let radiusCardMacos: CGFloat = 12.0
    static let radiusSheet: CGFloat = 24.0
    static let driftBannerWidth: CGFloat = 360.0
    static let driftBannerHeight: CGFloat = 384.0
    static let driftBannerBorderAlpha: Double = 0.35
    static let motionStandardMs: Double = 220
    static let motionMaxMs: Double = 320
    static let springResponse: Double = 0.35
    static let springDampingFraction: Double = 0.85
    static let pillarTintAlpha: Double = 0.14
}

extension Color {
    /// Token hex initializer (0xRRGGBB, Doc 01 §8-1: tokens only).
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
