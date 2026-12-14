import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _arb(String name) =>
    jsonDecode(File('lib/l10n/$name').readAsStringSync())
        as Map<String, dynamic>;

Set<String> _keys(Map<String, dynamic> arb) =>
    arb.keys.where((key) => !key.startsWith('@')).toSet();

/// TASK-009 edit 11: every user-facing string is translated. The Arabic file
/// must cover the English template key-for-key so a screen can never fall back
/// to English mid-locale.
void main() {
  test('every English key has an Arabic translation (and vice versa)', () {
    final english = _keys(_arb('app_en.arb'));
    final arabic = _keys(_arb('app_ar.arb'));

    expect(
      arabic.difference(english),
      isEmpty,
      reason: 'Arabic keys missing from the English template',
    );
    expect(
      english.difference(arabic),
      isEmpty,
      reason: 'English keys missing from the Arabic file',
    );
  });

  test('no Arabic value is left as the English placeholder', () {
    final english = _arb('app_en.arb');
    final arabic = _arb('app_ar.arb');
    final sameAsEnglish = _keys(english).where(
      (key) => arabic[key] == english[key],
    );
    // Brand names and language endonyms are the only legitimate identical
    // values; anything else means a string was not actually translated.
    expect(
      sameAsEnglish.toSet(),
      {'appTitle', 'languageEnglish', 'languageArabic'},
      reason: 'Untranslated Arabic values found: $sameAsEnglish',
    );
  });
}
