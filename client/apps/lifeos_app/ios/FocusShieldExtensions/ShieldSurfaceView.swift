import SwiftUI

/// SwiftUI rendition of the frosted Obsidian Shield (Doc 01 §5-19, TASK-105).
///
/// The system shield extension can only return a `ShieldConfiguration`; this
/// view carries the identical tokens, copy and hierarchy for previews, the
/// Swift test suite and the real device/simulator evidence renders. Every
/// color, spacing and radius comes from the generated `LifeOSTokens` extension
/// (Doc 01 §8-1).
struct ShieldSurfaceView: View {
  let copy: ShieldCopy

  var body: some View {
    ZStack {
      LifeOSTokens.surfacesCanvasDark.ignoresSafeArea()
      VStack(alignment: .leading, spacing: LifeOSTokens.spaceSm) {
        HStack(spacing: LifeOSTokens.spaceXs) {
          Image(systemName: "scope")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(LifeOSTokens.pillarHighlight)
          Text("Laser Mode")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(LifeOSTokens.pillarHighlight)
          Spacer(minLength: LifeOSTokens.spaceXs)
          if let remaining = copy.remainingText {
            Text(remaining)
              .font(.footnote.weight(.semibold))
              .monospacedDigit()
              .foregroundStyle(LifeOSTokens.textSecondaryDark)
          }
        }
        Text(copy.title)
          .font(.title2.weight(.bold))
          .foregroundStyle(LifeOSTokens.textPrimaryDark)
          .multilineTextAlignment(.leading)
          .fixedSize(horizontal: false, vertical: true)
        Text(copy.question)
          .font(.body)
          .foregroundStyle(LifeOSTokens.textSecondaryDark)
          .multilineTextAlignment(.leading)
          .fixedSize(horizontal: false, vertical: true)
        Spacer(minLength: LifeOSTokens.spaceSm)
        VStack(spacing: LifeOSTokens.spaceXs) {
          Text(copy.primaryLabel)
            .font(.headline)
            .foregroundStyle(LifeOSTokens.textOnAccentDark)
            .frame(maxWidth: .infinity, minHeight: LifeOSTokens.spaceTouchTarget)
            .background(LifeOSTokens.pillarHighlight)
            .clipShape(
              RoundedRectangle(cornerRadius: LifeOSTokens.radiusCardIos)
            )
          Text(copy.secondaryLabel)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(LifeOSTokens.textSecondaryDark)
            .frame(maxWidth: .infinity, minHeight: LifeOSTokens.spaceTouchTarget)
        }
      }
      .padding(LifeOSTokens.spaceMd)
      .background(
        RoundedRectangle(cornerRadius: LifeOSTokens.radiusSheet)
          .fill(LifeOSTokens.surfacesSurfaceDark.opacity(0.86))
          .overlay(
            RoundedRectangle(cornerRadius: LifeOSTokens.radiusSheet)
              .stroke(LifeOSTokens.surfacesBorderSubtleDark, lineWidth: 1)
          )
      )
      .padding(LifeOSTokens.spaceSm)
    }
    .environment(\.layoutDirection, .leftToRight)
  }
}
