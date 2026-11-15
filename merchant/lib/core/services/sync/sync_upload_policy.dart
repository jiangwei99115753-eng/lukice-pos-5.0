import '../../errors/app_error_codes.dart';

/// Transient upload failures worth retrying (HTTP timeout, lock busy, bad echo).
bool isTransientUploadError(Object? error) {
  final code = AppErrors.normalize(error);
  return code == AppErrors.networkOrServer.code ||
      code == AppErrors.menuScriptBusy.code;
}

DateTime parseUploadedAt(Object? raw) {
  final text = raw?.toString().trim() ?? '';
  if (text.isEmpty) {
    throw FormatException('Missing uploadedAt');
  }
  return DateTime.parse(text).toUtc();
}

Duration transientRetryDelay(int attempt) => Duration(seconds: attempt * 2);

DateTime? transientNextAttemptAt(Object? error) {
  if (!isTransientUploadError(error)) {
    return null;
  }
  return DateTime.now().toUtc().add(const Duration(minutes: 1));
}
