import 'package:campus_notify/core/monitoring/telemetry_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TelemetryService', () {
    test('sanitizeText menyamarkan email, bearer token, dan query token', () {
      const raw =
          'Gagal login mahasiswa@polinema.ac.id dengan Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.abc pada https://api.kampus.id/auth?token=secret123';

      final sanitized = TelemetryService.sanitizeText(raw);

      expect(sanitized, isNot(contains('mahasiswa@polinema.ac.id')));
      expect(sanitized, isNot(contains('eyJhbGciOiJIUzI1NiJ9.abc')));
      expect(sanitized, isNot(contains('secret123')));
      expect(sanitized, contains('[REDACTED_EMAIL]'));
      expect(sanitized, contains('Bearer [REDACTED_TOKEN]'));
      expect(sanitized, contains('token=[REDACTED]'));
    });

    test(
      'sanitizeParameters membuang kunci sensitif dan menyamarkan nilai',
      () {
        final cleaned = TelemetryService.sanitizeParameters({
          'screen_name': 'home',
          'email': 'rahasia@polinema.ac.id',
          'token': 'jwt-rahasia',
          'password': 'password123',
          'note': 'Hubungi admin@kampus.ac.id',
        });

        expect(cleaned.containsKey('email'), isFalse);
        expect(cleaned.containsKey('token'), isFalse);
        expect(cleaned.containsKey('password'), isFalse);
        expect(cleaned['screen_name'], 'home');
        expect(cleaned['note'], 'Hubungi [REDACTED_EMAIL]');
      },
    );

    test(
      'logBetaFeedbackSent mengirim event non-sensitif yang benar',
      () async {
        String? loggedName;
        Map<String, Object>? loggedParams;

        final service = TelemetryService(
          onLogEvent: (name, params) async {
            loggedName = name;
            loggedParams = params;
          },
        );

        await service.logBetaFeedbackSent(screenName: 'home');

        expect(loggedName, 'beta_feedback_sent');
        expect(loggedParams, {'screen_name': 'home'});
      },
    );

    test(
      'recordNonFatalError menyamarkan reason dan mengirim fatal=false',
      () async {
        String? recordedReason;
        bool? isFatal;

        final service = TelemetryService(
          onRecordError: (error, stack, {reason, fatal = false}) async {
            recordedReason = reason;
            isFatal = fatal;
          },
        );

        await service.recordNonFatalError(
          StateError('Test non-fatal'),
          StackTrace.current,
          reason: 'User user@polinema.ac.id gagal memanggil ?token=abc',
        );

        expect(isFatal, isFalse);
        expect(recordedReason, isNot(contains('user@polinema.ac.id')));
        expect(recordedReason, isNot(contains('abc')));
        expect(recordedReason, contains('[REDACTED_EMAIL]'));
        expect(recordedReason, contains('token=[REDACTED]'));
      },
    );
  });
}
