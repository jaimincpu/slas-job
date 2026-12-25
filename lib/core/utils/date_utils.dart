import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

/// Parses Firestore Timestamp, DateTime, or ISO string safely.
DateTime? parseFirestoreDate(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

/// Formats a date like `06 Dec 2026`.
String formatShortDate(DateTime? date) {
  if (date == null) return 'N/A';
  return DateFormat('dd MMM yyyy').format(date);
}

/// Formats a date and time like `06 Dec 2026, 03:30 PM`.
String formatDateTime(DateTime? date) {
  if (date == null) return 'N/A';
  return DateFormat('dd MMM yyyy, hh:mm a').format(date);
}

/// Returns human-friendly remaining time until [expiryDate].
String formatExpiryCountdown(DateTime? expiryDate) {
  if (expiryDate == null) return 'No deadline';
  final now = DateTime.now();
  final diff = expiryDate.difference(now);
  if (diff.isNegative) return 'Expired';
  if (diff.inDays >= 1) {
    return '${diff.inDays}d left';
  }
  if (diff.inHours >= 1) {
    return '${diff.inHours}h left';
  }
  return '${diff.inMinutes.clamp(1, 59)}m left';
}
