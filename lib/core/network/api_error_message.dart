import 'package:dio/dio.dart';

/// The exact `detail` the backend sends when a pharmacist or courier has not
/// been verified yet (contract update #1).
const verificationRequiredDetail = 'Professional verification required';

/// True when [error] is the "your application is still under review" 403.
/// Screens should show the review state for this, and must never log out.
bool isVerificationRequired(Object error) {
  if (error is! DioException) return false;
  if (error.response?.statusCode != 403) return false;
  final data = error.response?.data;
  return data is Map && data['detail'] == verificationRequiredDetail;
}

/// A short, person-friendly message for a failed request.
String apiErrorMessage(
  Object error, {
  String fallback = 'Something went wrong. Please try again.',
}) {
  if (error is! DioException) return fallback;

  if (isVerificationRequired(error)) {
    return 'Your account is still being reviewed.';
  }

  final status = error.response?.statusCode;
  if (status == 429) return 'Too many requests. Please try again later.';
  if (status != null && status >= 500) {
    return 'The service is temporarily unavailable. Please try again.';
  }

  final data = error.response?.data;
  if (data is Map) {
    final detail = data['detail'];
    if (detail is String && detail.isNotEmpty) return detail;
  }

  if (error.type == DioExceptionType.connectionError ||
      error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.receiveTimeout ||
      error.type == DioExceptionType.sendTimeout) {
    return 'Unable to reach OSBRONT. Check your connection and try again.';
  }

  return fallback;
}

/// True for the 409 "Payment required" a pharmacist gets when they try to
/// process a catalog order the patient has not paid for yet.
bool isPaymentRequired(Object error) {
  if (error is! DioException) return false;
  if (error.response?.statusCode != 409) return false;
  final data = error.response?.data;
  final detail = data is Map ? data['detail'] : null;
  return detail is String && detail.toLowerCase().contains('payment required');
}
