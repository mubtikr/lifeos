/// Active subscription card (TASK-402B; T-P3-02; Doc 07 §6.3-45): provider,
/// included-courses badge and expandable catalog, 30-day usage meter,
/// localized renewal date, catalog indexing status and Edit / Mark-cancelled
/// overflow actions.
library;

import 'package:flutter/services.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_audit.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_decimal.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_choice_chip.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_skeleton.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

enum _SubscriptionMenuAction { edit, cancel }

/// One active subscription synced from Finance or registered manually.
class SubscriptionCard extends StatefulWidget {
  /// Creates a subscription card.
  const SubscriptionCard({
    required this.subscription,
    required this.strings,
    this.onLoadCatalog,
    this.onAddCourse,
    this.onEdit,
    this.onMarkCancelled,
    super.key,
  });

  /// Subscription view.
  final KnowledgeSubscriptionView subscription;

  /// Localized copy.
  final KnowledgeStrings strings;

  /// Lazily loads the indexed included courses; null on failure.
  final Future<List<CatalogCourseView>?> Function(String subscriptionId)?
  onLoadCatalog;

  /// Adds one included course to the owned shelf; false on failure.
  final Future<bool> Function(CatalogCourseView course)? onAddCourse;

  /// Opens the edit sheet.
  final VoidCallback? onEdit;

  /// Marks the subscription as cancelled after user confirmation.
  final VoidCallback? onMarkCancelled;

  @override
  State<SubscriptionCard> createState() => _SubscriptionCardState();
}

class _SubscriptionCardState extends State<SubscriptionCard> {
  bool _expanded = false;
  bool _loading = false;
  bool _failed = false;
  List<CatalogCourseView>? _courses;
  String? _addingId;

  Future<void> _toggleCourses() async {
    if (_expanded) {
      setState(() => _expanded = false);
      return;
    }
    setState(() => _expanded = true);
    if (_courses != null) return;
    await _loadCourses();
  }

  Future<void> _loadCourses() async {
    final loader = widget.onLoadCatalog;
    if (loader == null) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    final loaded = await loader(widget.subscription.id);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _failed = loaded == null;
      _courses = loaded;
    });
  }

  Future<void> _addCourse(CatalogCourseView course) async {
    final adder = widget.onAddCourse;
    if (adder == null || _addingId != null) return;
    setState(() => _addingId = course.id);
    final ok = await adder(course);
    if (!mounted) return;
    setState(() => _addingId = null);
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          ok ? widget.strings.courseAddedSnack : widget.strings.addCourseFailed,
        ),
      ),
    );
  }

  Future<void> _copyLink(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(widget.strings.linkCopied)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = widget.strings;
    final subscription = widget.subscription;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final cost =
        KnowledgeAmount.tryParse(subscription.cost)?.format() ??
        subscription.cost;
    final usagePercent = usageMeterPercent(subscription.last30dUsageMin);
    final usagePercentLabel = '${usagePercent.round()}';
    final usageLabel =
        KnowledgeAmount.tryParse(subscription.last30dUsageMin)?.formatWhole() ??
        '0';
    final renewal = parseDateOnly(subscription.nextRenewalDate);
    final synced = parseDateOnly(subscription.lastSyncedAt);
    final catalogStatus = subscription.effectiveCatalogStatus;
    final count = subscription.catalogItemCount;
    final canExpand =
        widget.onLoadCatalog != null &&
        (count > 0 ||
            catalogStatus == CatalogIndexStatus.indexed ||
            catalogStatus == CatalogIndexStatus.empty);
    final hasMenu = widget.onEdit != null || widget.onMarkCancelled != null;
    final cancelled = !subscription.active;

    final catalogLine = switch (catalogStatus) {
      CatalogIndexStatus.pending => strings.catalogPending,
      CatalogIndexStatus.failed => strings.catalogFailed,
      CatalogIndexStatus.empty => strings.catalogEmpty,
      CatalogIndexStatus.indexed => null,
      null => count == 0 ? strings.noIncludedCourses : null,
    };

    return Opacity(
      opacity: cancelled ? 0.72 : 1,
      child: LifeOsSurface(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    subscription.providerName,
                    style: theme.textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                if (cancelled)
                  KnowledgeChoiceChip(
                    label: strings.cancelledBadge,
                    selected: false,
                  )
                else if (count > 0)
                  Flexible(
                    child: KnowledgeChoiceChip(
                      label: strings.includedCoursesBadge(count),
                      selected: true,
                    ),
                  ),
                if (hasMenu)
                  PopupMenuButton<_SubscriptionMenuAction>(
                    key: ValueKey<String>(
                      'subscription-menu-${subscription.id}',
                    ),
                    tooltip: strings.itemMenuTooltip,
                    icon: const Icon(Icons.more_horiz),
                    onSelected: (action) {
                      switch (action) {
                        case _SubscriptionMenuAction.edit:
                          widget.onEdit?.call();
                        case _SubscriptionMenuAction.cancel:
                          widget.onMarkCancelled?.call();
                      }
                    },
                    itemBuilder: (context) => [
                      if (widget.onEdit != null)
                        PopupMenuItem(
                          key: ValueKey<String>(
                            'subscription-menu-edit-${subscription.id}',
                          ),
                          value: _SubscriptionMenuAction.edit,
                          child: Text(strings.editAction),
                        ),
                      if (widget.onMarkCancelled != null && subscription.active)
                        PopupMenuItem(
                          key: ValueKey<String>(
                            'subscription-menu-cancel-${subscription.id}',
                          ),
                          value: _SubscriptionMenuAction.cancel,
                          child: Text(strings.markCancelledAction),
                        ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.costLine(
                cost,
                subscription.currency,
                subscription.billingCycle,
              ),
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
            if (synced != null && !cancelled) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(
                strings.lastSyncedLabel(strings.formatDate(synced)),
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
            if (catalogLine != null && !cancelled) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(
                catalogLine,
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
            if (catalogStatus == CatalogIndexStatus.failed &&
                widget.onLoadCatalog != null &&
                !canExpand &&
                !cancelled) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: LifeOsTextButton(
                  key: ValueKey<String>(
                    'subscription-catalog-retry-${subscription.id}',
                  ),
                  label: strings.retry,
                  onPressed: _loading ? null : _toggleCourses,
                ),
              ),
            ],
            const SizedBox(height: LifeOSTokens.spaceSm),
            Row(
              children: [
                MomentumRing(
                  value: usagePercent,
                  pillarColor: LifeOSTokens.pillarKnowledge,
                  size: LifeOSTokens.spaceTouchTarget + LifeOSTokens.spaceMd,
                  semanticLabel: strings.usageMeterSemantics(usagePercentLabel),
                ),
                const SizedBox(width: LifeOSTokens.spaceSm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.usageMinutes(usageLabel),
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: LifeOSTokens.spaceXs),
                      Text(
                        strings.renewsOn(renewal),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (canExpand) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: LifeOsTextButton(
                  key: ValueKey<String>(
                    'subscription-catalog-toggle-${subscription.id}',
                  ),
                  label: strings.showCoursesAction(count),
                  onPressed: _toggleCourses,
                ),
              ),
            ],
            if (_expanded) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              if (_loading)
                const KnowledgeSkeleton(height: LifeOSTokens.spaceXl)
              else if (_failed)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.catalogFailed,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: secondary,
                      ),
                    ),
                    LifeOsTextButton(
                      label: strings.retry,
                      onPressed: _loadCourses,
                    ),
                  ],
                )
              else if ((_courses ?? const []).isEmpty)
                Text(
                  strings.catalogEmpty,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                )
              else
                for (final course in _courses!)
                  _CourseRow(
                    course: course,
                    strings: strings,
                    adding: _addingId == course.id,
                    onAdd: widget.onAddCourse == null
                        ? null
                        : () => _addCourse(course),
                    onCopyLink: (course.bestUrl == null)
                        ? null
                        : () => _copyLink(course.bestUrl!),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CourseRow extends StatelessWidget {
  const _CourseRow({
    required this.course,
    required this.strings,
    required this.adding,
    this.onAdd,
    this.onCopyLink,
  });

  final CatalogCourseView course;
  final KnowledgeStrings strings;
  final bool adding;
  final VoidCallback? onAdd;
  final VoidCallback? onCopyLink;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final meta = <String>[
      if (course.durationMin != null)
        strings.durationLabel(course.durationMin!),
      if (course.goalRelevanceScore != null)
        strings.relevanceLabel(
          KnowledgeAmount.tryParse(
                course.goalRelevanceScore,
              )?.multiplyInt(100).formatWhole() ??
              course.goalRelevanceScore!,
        ),
    ];
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            course.courseTitle,
            style: theme.textTheme.bodyMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (meta.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              meta.join(' · '),
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
          ],
          if (course.topics.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              course.topics.join(' · '),
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (onAdd != null || onCopyLink != null)
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              children: [
                if (onAdd != null)
                  LifeOsTextButton(
                    key: ValueKey<String>('add-course-${course.id}'),
                    label: adding
                        ? strings.syncing
                        : strings.addCourseToLibrary,
                    onPressed: adding ? null : onAdd,
                  ),
                if (onCopyLink != null)
                  LifeOsTextButton(
                    key: ValueKey<String>('copy-course-link-${course.id}'),
                    label: strings.copyLink,
                    onPressed: onCopyLink,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
