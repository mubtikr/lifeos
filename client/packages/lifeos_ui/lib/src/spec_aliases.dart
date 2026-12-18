/// Spec-name aliases for the shipped primitives.
///
/// Doc 08 TASK-004 names the shared components `LifeCard`, `ObsidianShimmer`,
/// `EmptySanctuaryView` and `CalmErrorView`; the implementations shipped with
/// TASK-001 use `LifeOsSurface`, `LoadingShimmer`, `EmptyStateView` and
/// `ErrorStateView`. Both names resolve to the same implementation.
library;

import 'package:lifeos_ui/src/direction.dart';
import 'package:lifeos_ui/src/layout.dart';
import 'package:lifeos_ui/src/state_views.dart';

/// Doc 08 TASK-004 name for the shared surface primitive ([LifeOsSurface]).
typedef LifeCard = LifeOsSurface;

/// Doc 08 TASK-004 name for [LoadingShimmer].
typedef ObsidianShimmer = LoadingShimmer;

/// Doc 08 TASK-004 name for [EmptyStateView].
typedef EmptySanctuaryView = EmptyStateView;

/// Doc 08 TASK-004 name for [ErrorStateView].
typedef CalmErrorView = ErrorStateView;

/// Doc 08 name for the shared page scaffold.
typedef ScreenScaffold = LifeOsPageScaffold;

/// Doc 08 name for the RTL-aware icon.
typedef LifeOsIconDirectional = DirectionalIcon;
