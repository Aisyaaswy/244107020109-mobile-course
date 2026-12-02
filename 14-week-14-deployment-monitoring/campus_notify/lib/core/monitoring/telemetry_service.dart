import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provider untuk mengakses [TelemetryService] secara terpusat dan mudah di-mock saat testing.
final telemetryServiceProvider = Provider<TelemetryService>((ref) {
  return TelemetryService();
});

/// Layanan monitoring & telemetry aplikasi (Firebase Crashlytics + Firebase Analytics).
///
/// Memastikan tidak ada kredensial, email, token, atau PII yang terkirim ke layanan telemetry.
class TelemetryService {
  static const Set<String> _sensitiveKeys = {
    'token',
    'access_token',
    'refresh_token',
    'password',
    'email',
    'authorization',
    'secret',
    'api_key',
    'uid',
    'user_id',
    'cookie',
  };

  static final RegExp _emailPattern = RegExp(
    r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}',
  );
  static final RegExp _bearerPattern = RegExp(
    r'Bearer\s+[A-Za-z0-9\-._~+/]+=*',
    caseSensitive: false,
  );
  static final RegExp _tokenQueryPattern = RegExp(
    r'([?&](?:token|key|secret|auth|password)=)[^&\s]+',
    caseSensitive: false,
  );

  final Future<void> Function(String name, Map<String, Object>? parameters)?
  onLogEvent;
  final Future<void> Function(
    Object error,
    StackTrace stack, {
    String? reason,
    bool fatal,
  })?
  onRecordError;

  TelemetryService({this.onLogEvent, this.onRecordError});

  bool get _isFirebaseReady => Firebase.apps.isNotEmpty;

  /// Menyaring pesan teks agar bebas dari email, Bearer token, maupun query parameter sensitif.
  static String sanitizeText(String input) {
    return input
        .replaceAll(_emailPattern, '[REDACTED_EMAIL]')
        .replaceAll(_bearerPattern, 'Bearer [REDACTED_TOKEN]')
        .replaceAllMapped(_tokenQueryPattern, (m) => '${m.group(1)}[REDACTED]');
  }

  /// Menyaring parameter Analytics agar kunci atau nilai sensitif tidak pernah dikirim.
  static Map<String, Object> sanitizeParameters(Map<String, Object?> raw) {
    final cleaned = <String, Object>{};
    raw.forEach((key, value) {
      if (value == null) return;
      final normalizedKey = key.toLowerCase();
      if (_sensitiveKeys.contains(normalizedKey)) {
        return;
      }
      if (value is String) {
        cleaned[key] = sanitizeText(value);
      } else if (value is num) {
        cleaned[key] = value;
      } else {
        cleaned[key] = sanitizeText(value.toString());
      }
    });
    return cleaned;
  }

  /// Mengirim event Analytics non-sensitif.
  Future<void> logEvent({
    required String name,
    Map<String, Object?> parameters = const {},
  }) async {
    final safeParams = sanitizeParameters(parameters);
    if (onLogEvent != null) {
      await onLogEvent!(name, safeParams);
      return;
    }
    if (!_isFirebaseReady) {
      debugPrint(
        '[Telemetry] Skip Analytics "$name" (Firebase not initialized)',
      );
      return;
    }
    await FirebaseAnalytics.instance.logEvent(
      name: name,
      parameters: safeParams.isEmpty ? null : safeParams,
    );
  }

  /// Event saat pengguna mengirim umpan balik / verifikasi telemetry beta (contoh Codelab 14).
  Future<void> logBetaFeedbackSent({String screenName = 'home'}) {
    return logEvent(
      name: 'beta_feedback_sent',
      parameters: {'screen_name': screenName},
    );
  }

  /// Event saat pengguna membuka detail pengumuman (tanpa data pribadi pengguna).
  Future<void> logAnnouncementViewed({
    required String announcementId,
    String screenName = 'announcement_detail',
  }) {
    return logEvent(
      name: 'announcement_viewed',
      parameters: {
        'screen_name': screenName,
        'announcement_id': announcementId,
      },
    );
  }

  /// Mencatat error non-fatal ke Firebase Crashlytics dengan konteks yang disanitasi.
  Future<void> recordNonFatalError(
    Object error,
    StackTrace stack, {
    String? reason,
  }) async {
    final safeReason = reason != null ? sanitizeText(reason) : null;
    if (onRecordError != null) {
      await onRecordError!(error, stack, reason: safeReason, fatal: false);
      return;
    }
    if (!_isFirebaseReady) {
      debugPrint(
        '[Telemetry] Skip Crashlytics non-fatal (Firebase not initialized)',
      );
      return;
    }
    await FirebaseCrashlytics.instance.recordError(
      error,
      stack,
      reason: safeReason,
      fatal: false,
    );
  }

  /// Memicu crash fatal khusus untuk verifikasi dashboard Crashlytics pada perangkat uji.
  void triggerTestFatalCrash() {
    if (!_isFirebaseReady) {
      debugPrint(
        '[Telemetry] Skip fatal crash test (Firebase not initialized)',
      );
      return;
    }
    FirebaseCrashlytics.instance.crash();
  }
}
