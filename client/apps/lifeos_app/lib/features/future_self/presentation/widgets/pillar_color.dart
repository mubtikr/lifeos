/// Maps a backend pillar key to its semantic LifeOSTokens color
/// (Doc 01 §3-B: pillar colors consistent across charts, rings and badges).
library;

import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic pillar color for [pillarKey].
Color pillarColor(String pillarKey) => switch (pillarKey) {
  'deen' => LifeOSTokens.pillarSpiritual,
  'health' => LifeOSTokens.pillarHealth,
  'finance' => LifeOSTokens.pillarFinance,
  'family' => LifeOSTokens.pillarFamily,
  'growth' => LifeOSTokens.pillarKnowledge,
  'career' => LifeOSTokens.pillarKnowledge,
  'business' => LifeOSTokens.pillarHighlight,
  _ => LifeOSTokens.pillarHighlight,
};
