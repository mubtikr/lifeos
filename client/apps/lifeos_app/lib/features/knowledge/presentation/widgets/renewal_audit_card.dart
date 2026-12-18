/// 5-Day Pre-Renewal Unused Subscription Audit Card (TASK-402B; Doc 03
/// §5.2-15, Doc 07 §6.3-45).
///
/// Visible only while [isRenewalAuditDue] holds (renewal in the next 5 days
/// and near-zero 30-day usage); the prompt compares queueing an included
/// course against cancelling to save the exact annual cost.
library;

import 'package:lifeos_app/features/knowledge/domain/knowledge_audit.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_decimal.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the calm cancel-guidance sheet (no cancel endpoint exists on the
/// merged contract, so the app never pretends a cancellation happened).
Future<void> showCancelGuidanceSheet(
  BuildContext context, {
  required String providerName,
  required String annual,
  required String currency,
}) {
  final strings = KnowledgeStrings.of(context);
  final theme = Theme.of(context);
  final dark = theme.brightness == Brightness.dark;
  final surface = dark
      ? LifeOSTokens.surfacesSurfaceDark
      : LifeOSTokens.surfacesSurfaceLight;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => Material(
      color: surface,
      clipBehavior: Clip.antiAlias,
      borderRadius: const BorderRadiusDirectional.vertical(
        top: Radius.circular(LifeOSTokens.radiusSheet),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                strings.cancelSheetTitle(providerName),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              Text(
                strings.cancelSheetBody(providerName, annual, currency),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              LifeOsTextButton(
                label: strings.close,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The 5-Day Renewal Audit Card.
class RenewalAuditCard extends StatefulWidget {
  /// Creates the audit card.
  const RenewalAuditCard({
    required this.subscription,
    required this.today,
    required this.strings,
    required this.onQueueIncludedCourse,
    super.key,
  });

  /// The due subscription.
  final KnowledgeSubscriptionView subscription;

  /// Deterministic reference date for the countdown copy.
  final DateTime today;

  /// Localized copy.
  final KnowledgeStrings strings;

  /// Queues an included course from the indexed catalog; false on failure.
  final Future<bool> Function() onQueueIncludedCourse;

  @override
  State<RenewalAuditCard> createState() => _RenewalAuditCardState();
}

class _RenewalAuditCardState extends State<RenewalAuditCard> {
  bool _busy = false;
  bool _failed = false;
  bool _queued = false;

  Future<void> _queue() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final ok = await widget.onQueueIncludedCourse();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failed = !ok;
      _queued = ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final strings = widget.strings;
    final subscription = widget.subscription;
    final days =
        daysUntilRenewal(
          widget.today,
          parseDateOnly(subscription.nextRenewalDate),
        ) ??
        0;
    final cost =
        KnowledgeAmount.tryParse(subscription.cost)?.format() ??
        subscription.cost;
    final annual =
        annualSubscriptionCost(
          subscription.cost,
          subscription.billingCycle,
        )?.format() ??
        cost;
    final minutes =
        KnowledgeAmount.tryParse(subscription.last30dUsageMin)?.formatWhole() ??
        '0';
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            strings.auditRenews(
              subscription.providerName,
              days,
              cost,
              subscription.currency,
            ),
            style: theme.textTheme.titleSmall?.copyWith(
              color: LifeOSTokens.statusWarning,
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.auditLogged(minutes),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          LifeOsTextButton(
            label: strings.queueIncludedCourse,
            onPressed: _busy ? null : _queue,
          ),
          if (_queued) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.queueSuccess,
              style: theme.textTheme.bodySmall?.copyWith(
                color: LifeOSTokens.statusPositive,
              ),
            ),
          ],
          LifeOsTextButton(
            label: strings.cancelAndSave(annual, subscription.currency),
            onPressed: _busy
                ? null
                : () => showCancelGuidanceSheet(
                    context,
                    providerName: subscription.providerName,
                    annual: annual,
                    currency: subscription.currency,
                  ),
          ),
          if (_failed) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.queueFailed,
              style: theme.textTheme.bodySmall?.copyWith(
                color: dark
                    ? LifeOSTokens.statusUrgent
                    : LifeOSTokens.textPrimaryLight,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
