/// Spec-name aliases for the shipped primitives.
///
/// Doc 08 TASK-004 names the shared components `LifeCard`, `ObsidianShimmer`,
/// `EmptySanctuaryView` and `CalmErrorView`; the implementations shipped with
/// TASK-001 use `LifeOsCard`, `LoadingShimmer`, `EmptyStateView` and
/// `ErrorStateView`. Renaming them would churn files outside this task's
/// Allowed PR Scope (`today_home_shell.dart` and its tests), so the spec
/// vocabulary is provided as type aliases — both names resolve to the same
/// implementation, and the first-run screens consume the Doc 08 names.
library;

import 'package:lifeos_ui/src/lifeos_card.dart';
import 'package:lifeos_ui/src/state_views.dart';

/// Doc 08 TASK-004 name for [LifeOsCard].
typedef LifeCard = LifeOsCard;

/// Doc 08 TASK-004 name for [LoadingShimmer].
typedef ObsidianShimmer = LoadingShimmer;

/// Doc 08 TASK-004 name for [EmptyStateView].
typedef EmptySanctuaryView = EmptyStateView;

/// Doc 08 TASK-004 name for [ErrorStateView].
typedef CalmErrorView = ErrorStateView;
