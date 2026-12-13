# lifeos_ui

LifeOS shared Flutter design system (Doc 07 §1-8): generated `LifeOSTokens`,
the calm surface primitives (`LifeOsCard`, `LifeOsButton`, `LifeOsTextButton`),
the five states (`LoadingShimmer`, `EmptyStateView`, `ErrorStateView`,
`OfflineBanner`), and the golden-test harness consumed by `lifeos_app`.

All colours, spacing, radii, and motion come from `LifeOSTokens`, generated
from `packages/design-tokens/tokens.json`. Never hardcode a hex value or a
magic spacing number in a widget.
