/// One chat bubble: user or coach prose plus inline structured cards
/// (TASK-404; Doc 07 §6.4; T-W5-03 streaming cursor, full-width cards).
library;

import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/coach_card_slot.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders one coach thread message.
class CoachMessageBubble extends StatelessWidget {
  /// Creates the bubble for [message].
  const CoachMessageBubble({required this.message, super.key});

  /// Message to render.
  final CoachMessageView message;

  @override
  Widget build(BuildContext context) {
    final strings = FutureSelfStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final isUser = message.role == CoachRole.user;
    final hasText = message.text.isNotEmpty;
    final isTyping =
        !isUser && message.streaming && !hasText && message.cards.isEmpty;
    final showBubble = isTyping || hasText || message.cards.isEmpty;

    return Column(
      crossAxisAlignment: isUser
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        if (showBubble)
          Align(
            alignment: isUser
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: LifeOSTokens.spaceXl * 8,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: isUser
                      ? (dark
                            ? LifeOSTokens.surfacesElevatedDark
                            : LifeOSTokens.surfacesElevatedLight)
                      : (dark
                            ? LifeOSTokens.surfacesSurfaceDark
                            : LifeOSTokens.surfacesSurfaceLight),
                  borderRadius: BorderRadius.circular(
                    LifeOSTokens.radiusCardIos,
                  ),
                  border: Border.all(
                    color: dark
                        ? LifeOSTokens.surfacesBorderSubtleDark
                        : LifeOSTokens.surfacesBorderSubtleLight,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(
                    LifeOSTokens.spaceSm,
                  ),
                  child: isTyping
                      ? Semantics(
                          liveRegion: true,
                          label: strings.typingHint,
                          child: ExcludeSemantics(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  strings.typingHint,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                                const SizedBox(width: LifeOSTokens.spaceXs),
                                const _StreamCursor(),
                              ],
                            ),
                          ),
                        )
                      : Text.rich(
                          TextSpan(
                            text: message.text,
                            children: [
                              if (message.streaming && !isUser)
                                const WidgetSpan(
                                  alignment: PlaceholderAlignment.middle,
                                  child: _StreamCursor(),
                                ),
                            ],
                          ),
                          style: theme.textTheme.bodyMedium,
                        ),
                ),
              ),
            ),
          ),
        if (message.cards.isNotEmpty)
          for (final card in message.cards) CoachCardSlot(card: card),
      ],
    );
  }
}

class _StreamCursor extends StatelessWidget {
  const _StreamCursor();

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    return const ExcludeSemantics(
      child: Padding(
        padding: EdgeInsetsDirectional.only(start: LifeOSTokens.spaceXs / 4),
        child: ColoredBox(
          color: LifeOSTokens.pillarHighlight,
          child: SizedBox(
            width: LifeOSTokens.spaceXs / 2,
            height: LifeOSTokens.spaceSm,
          ),
        ),
      ),
    );
  }
}
