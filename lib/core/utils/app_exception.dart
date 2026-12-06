/// A user-friendly error that can be shown directly in a snackbar.
class AppException implements Exception {
  final String message;
  const AppException(this.message);

  @override
  String toString() => message;
}
