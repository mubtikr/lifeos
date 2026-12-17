/// One chat bubble: user or coach prose plus inline structured cards
/// (TASK-404; Doc 07 §6.4).
library;

import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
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
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final isUser = message.role == CoachRole.user;
    return Align(
      alignment: isUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: LifeOSTokens.spaceXl * 8),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: isUser
                ? (dark
                      ? LifeOSTokens.surfacesElevatedDark
                      : LifeOSTokens.surfacesElevatedLight)
                : (dark
                      ? LifeOSTokens.surfacesSurfaceDark
                      : LifeOSTokens.surfacesSurfaceLight),
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            border: Border.all(
              color: dark
                  ? LifeOSTokens.surfacesBorderSubtleDark
                  : LifeOSTokens.surfacesBorderSubtleLight,
            ),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message.text, style: theme.textTheme.bodyMedium),
                for (final card in message.cards) CoachCardSlot(card: card),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
