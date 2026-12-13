# Design tokens

`tokens.json` is the single source of truth for every color, spacing, radius,
and motion value (Doc 01 §3/§7, Doc 06 §3.3-20). Widgets must reference the
generated `LifeOSTokens` constants — never raw hex or magic numbers.

Regenerate the Flutter tokens:

```sh
dart run packages/design-tokens/generate.dart
```

The generated file is
`client/packages/lifeos_ui/lib/src/generated/lifeos_tokens.dart` and is
committed so builds work without a token-generation step.
