import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/l10n/l10n_problem.dart';
import 'package:lifeos_app/features/onboarding/data/onboarding_gateway.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final ar = lookupAppLocalizations(const Locale('ar'));

  group('ServerProblem parsing', () {
    test('tryParse rejects null, empty, non-JSON and non-map bodies', () {
      expect(ServerProblem.tryParse(null), isNull);
      expect(ServerProblem.tryParse(''), isNull);
      expect(ServerProblem.tryParse('not json'), isNull);
      expect(ServerProblem.tryParse('[1, 2, 3]'), isNull);
      expect(ServerProblem.tryParse('null'), isNull);
    });

    test('tryParse reads a full RFC 7807 envelope', () {
      final problem = ServerProblem.tryParse(
        jsonEncode(<String, Object?>{
          'type': 'about:blank',
          'title': 'Bad Request',
          'status': 400,
          'detail': 'Email invalid',
          'instance': '/api/v1/auth/login',
          'code': 'invalid_request',
          'fields': <String, Object?>{'email': 'invalid_email'},
        }),
      );
      expect(problem, isNotNull);
      expect(problem!.type, 'about:blank');
      expect(problem.title, 'Bad Request');
      expect(problem.status, 400);
      expect(problem.detail, 'Email invalid');
      expect(problem.instance, '/api/v1/auth/login');
      expect(problem.code, 'invalid_request');
      expect(problem.fields, <String, Object?>{'email': 'invalid_email'});
    });

    test('fromResponseData accepts maps and strings, ignores others', () {
      expect(ServerProblem.fromResponseData(null), isNull);
      expect(ServerProblem.fromResponseData(42), isNull);
      expect(
        ServerProblem.fromResponseData(<String, Object?>{
          'code': 'rate_limited',
        })?.code,
        'rate_limited',
      );
      expect(
        ServerProblem.fromResponseData('{"code":"email_taken"}')?.code,
        'email_taken',
      );
    });

    test('fromMap tolerates non-string keys and coerces status', () {
      final problem = ServerProblem.fromMap(<Object?, Object?>{
        1: 'ignored',
        'status': '422',
        'code': 'invalid_request',
      });
      expect(problem, isNotNull);
      expect(problem!.status, 422);
      expect(problem.code, 'invalid_request');
      expect(ServerProblem.fromMap(null), isNull);
      expect(ServerProblem.fromMap('text'), isNull);
      expect(
        ServerProblem.fromMap(<String, Object?>{'status': 400.0})?.status,
        400,
      );
    });

    test('structured fields are read from nested envelopes', () {
      expect(
        ServerProblem.fromMap(<String, Object?>{
          'extensions': <String, Object?>{
            'fields': <String, Object?>{'password': 'too_short'},
          },
        })?.fields,
        <String, Object?>{'password': 'too_short'},
      );
      expect(
        ServerProblem.fromMap(<String, Object?>{
          'error': <String, Object?>{
            'invalid_fields': <String, Object?>{'code': 'expired'},
          },
        })?.fields,
        <String, Object?>{'code': 'expired'},
      );
      expect(
        ServerProblem.fromMap(<String, Object?>{
          'latest': <String, Object?>{
            'errors': <String, Object?>{'email': 'invalid'},
          },
        })?.fields,
        <String, Object?>{'email': 'invalid'},
      );
    });
  });

  group('localizedProblemMessage', () {
    test('localizes structured field errors in English and Arabic', () {
      expect(
        localizedProblemMessage(
          en,
          const ServerProblem(
            code: 'invalid_request',
            fields: <String, Object?>{'email': 'invalid_email'},
          ),
        ),
        en.authEmailInvalid,
      );
      expect(
        localizedProblemMessage(
          ar,
          const ServerProblem(fields: <String, Object?>{'email': 'invalid'}),
        ),
        ar.authEmailInvalid,
      );
      expect(
        localizedProblemMessage(
          ar,
          const ServerProblem(
            fields: <String, Object?>{'field': 'email', 'reason': 'invalid'},
          ),
        ),
        ar.authEmailInvalid,
      );
      expect(
        localizedProblemMessage(
          en,
          const ServerProblem(
            fields: <String, Object?>{
              'field': 'password',
              'reason': 'too_short',
            },
          ),
        ),
        en.authPasswordShort,
      );
      expect(
        localizedProblemMessage(
          en,
          const ServerProblem(
            fields: <String, Object?>{'new_password': 'too_short'},
          ),
        ),
        en.authPasswordShort,
      );
      expect(
        localizedProblemMessage(
          en,
          const ServerProblem(
            fields: <String, Object?>{'password': 'too_long'},
          ),
        ),
        en.authPasswordShort,
      );
      expect(
        localizedProblemMessage(
          en,
          const ServerProblem(
            fields: <String, Object?>{'reset_code': 'expired'},
          ),
        ),
        en.authInvalidCode,
      );
      expect(
        localizedProblemMessage(
          en,
          const ServerProblem(
            fields: <String, Object?>{
              'email': <String, Object?>{'reason': 'already_taken'},
            },
          ),
        ),
        en.authEmailTaken,
      );
    });

    test('localizes stable problem codes', () {
      expect(
        localizedProblemMessage(
          en,
          const ServerProblem(code: 'invalid_credentials'),
        ),
        en.authWrongCredentials,
      );
      expect(
        localizedProblemMessage(ar, const ServerProblem(code: 'email_taken')),
        ar.authEmailTaken,
      );
      expect(
        localizedProblemMessage(en, const ServerProblem(code: 'rate_limited')),
        en.authRateLimited,
      );
      for (final code in const <String>[
        'invalid_token',
        'token_expired',
        'token_reuse',
      ]) {
        expect(
          localizedProblemMessage(en, ServerProblem(code: code)),
          en.authInvalidCode,
          reason: code,
        );
      }
    });

    test('keeps legacy detail fallback for unstructured invalid_request', () {
      final problem = ServerProblem.tryParse(
        '{"code":"invalid_request","detail":'
        '"Password must be at least 8 characters"}',
      );
      expect(
        localizedProblemMessage(en, problem),
        'Password must be at least 8 characters',
      );
      expect(
        localizedProblemMessage(en, const ServerProblem(detail: 'Raw detail')),
        'Raw detail',
      );
    });

    test('never leaks raw detail when structured fields are unmatched', () {
      const problem = ServerProblem(
        code: 'invalid_request',
        fields: <String, Object?>{'unrelated': 'x'},
        detail: 'raw english detail',
      );
      expect(
        localizedProblemMessage(en, problem),
        en.serverErrorInvalidRequest,
      );
      expect(
        localizedProblemMessage(en, problem, fallback: 'Screen fallback'),
        'Screen fallback',
      );
    });

    test('falls back calmly for unknown codes and null problems', () {
      expect(
        localizedProblemMessage(
          en,
          const ServerProblem(code: 'quota_exceeded', detail: 'Detailed'),
        ),
        'Detailed',
      );
      expect(
        localizedProblemMessage(
          ar,
          const ServerProblem(code: 'quota_exceeded'),
        ),
        ar.serverErrorGeneric,
      );
      expect(
        localizedProblemMessage(
          ar,
          const ServerProblem(code: 'quota_exceeded'),
          fallback: 'بديل',
        ),
        'بديل',
      );
      expect(localizedProblemMessage(en, null), en.serverErrorInvalidRequest);
      expect(
        localizedProblemMessage(en, null, fallback: 'Try again'),
        'Try again',
      );
    });
  });

  group('onboarding over_constraint', () {
    test('prefers structured hour fields over the legacy detail regex', () {
      final failure = mapOnboardingFailure(
        const OnboardingApiException(
          status: 422,
          code: 'over_constraint',
          detail: 'legacy text',
          fields: <String, Object?>{
            'requested_hours': 42,
            'available_hours': 30.5,
            'deficit_hours': 11.5,
          },
        ),
      );
      expect(failure, isA<OverConstraintFailure>());
      final over = failure as OverConstraintFailure;
      expect(over.requested, '42');
      expect(over.available, '30.5');
      expect(over.deficit, '11.5');
      expect(over.detail, 'legacy text');
    });

    test('falls back to parsing the legacy detail regex', () {
      final failure = mapOnboardingFailure(
        const OnboardingApiException(
          status: 422,
          code: 'over_constraint',
          detail:
              'Your pillar floors of 42.0 hours exceed the capacity of '
              '32.5 hours by 9.5 hours.',
        ),
      );
      expect(failure, isA<OverConstraintFailure>());
      final over = failure as OverConstraintFailure;
      expect(over.requested, '42.0');
      expect(over.available, '32.5');
      expect(over.deficit, '9.5');
    });

    test('combines structured and regex values when only some are set', () {
      final failure = mapOnboardingFailure(
        const OnboardingApiException(
          status: 422,
          code: 'over_constraint',
          detail: 'floors of 40 hours exceed capacity of 30 hours by 10 hours',
          fields: <String, Object?>{'requested_hours': '41'},
        ),
      );
      final over = failure as OverConstraintFailure;
      expect(over.requested, '41');
      expect(over.available, '30');
      expect(over.deficit, '10');
    });
  });
}
