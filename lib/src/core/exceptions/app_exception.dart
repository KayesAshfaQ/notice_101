/// Base sealed exception for user-facing failures.
/// The presentation layer maps these to localized messages so users never see
/// raw errors.
sealed class AppException implements Exception {
  const AppException();
}

/// The device has no network connection.
final class OfflineException extends AppException {
  const OfflineException();
}

/// Loading the notices failed.
final class NoticesLoadException extends AppException {
  const NoticesLoadException();
}

/// Saving a notice change (mark read / unread) failed.
final class NoticesSaveException extends AppException {
  const NoticesSaveException();
}
