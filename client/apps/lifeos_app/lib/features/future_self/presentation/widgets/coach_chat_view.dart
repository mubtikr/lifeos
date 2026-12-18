/// Interactive Future Self Coach chat: thread list, inline cards, calm
/// error + retry and the message input (TASK-404; Doc 07 §6.4).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/future_self/application/coach_controller.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/coach_message_bubble.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the coach chat thread and input bar.
class CoachChatView extends ConsumerStatefulWidget {
  /// Creates the chat view.
  const CoachChatView({super.key});

  @override
  ConsumerState<CoachChatView> createState() => _CoachChatViewState();
}

class _CoachChatViewState extends ConsumerState<CoachChatView> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    ref.read(coachThreadProvider.notifier).send(text);
  }

  @override
  Widget build(BuildContext context) {
    final strings = FutureSelfStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final thread = ref.watch(coachThreadProvider);
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.coachTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceSm),
          if (thread.messages.isEmpty && !thread.sending)
            Text(
              strings.coachEmptyHint,
              style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: thread.messages.length,
              itemBuilder: (context, index) {
                final message = thread.messages[index];
                return Padding(
                  padding: const EdgeInsetsDirectional.only(
                    bottom: LifeOSTokens.spaceXs,
                  ),
                  child: CoachMessageBubble(
                    key: ValueKey<String>(message.id),
                    message: message,
                  ),
                );
              },
            ),
          if (thread.sending)
            const Padding(
              padding: EdgeInsetsDirectional.only(top: LifeOSTokens.spaceXs),
              child: LoadingShimmer(height: LifeOSTokens.spaceXl),
            ),
          if (thread.failed)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                top: LifeOSTokens.spaceXs,
              ),
              child: ErrorStateView(
                title: strings.errorTitle,
                message: strings.errorMessage,
                retryLabel: strings.retry,
                onRetry: () =>
                    ref.read(coachThreadProvider.notifier).retryLast(),
              ),
            ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey<String>('future-self-coach-input'),
                  controller: _controller,
                  minLines: 1,
                  maxLines: 3,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: strings.coachInputHint,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        LifeOSTokens.radiusCardMacos,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              SizedBox(
                width: LifeOSTokens.spaceTouchTarget,
                height: LifeOSTokens.spaceTouchTarget,
                child: IconButton(
                  key: const ValueKey<String>('future-self-coach-send'),
                  tooltip: strings.send,
                  onPressed: thread.sending ? null : _send,
                  icon: const Icon(Icons.send_rounded),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
