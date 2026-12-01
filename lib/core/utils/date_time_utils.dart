import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class DateTimeUtils {
  static String toStorageDate(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);

  static String todayStorageDate() => toStorageDate(DateTime.now());

  static DateTime parseStorageDate(String raw) {
    try {
      return DateFormat('yyyy-MM-dd').parse(raw);
    } catch (_) {
      try {
        return DateFormat('d MMM yyyy').parse(raw);
      } catch (_) {
        return DateTime.now();
      }
    }
  }

  static String formatDisplayDate(String storageDate) {
    final dt = parseStorageDate(storageDate);
    return DateFormat('d MMM yyyy').format(dt);
  }

  /// Parses "06:30 AM" or "14:15" into total minutes from midnight for sorting.
  static int parseTimeToMinutes(String timeStr) {
    final trimmed = timeStr.trim().toUpperCase();
    try {
      final isPm = trimmed.contains('PM');
      final isAm = trimmed.contains('AM');
      final clean = trimmed.replaceAll('AM', '').replaceAll('PM', '').trim();
      final parts = clean.split(':');
      if (parts.length == 2) {
        int hour = int.tryParse(parts[0].trim()) ?? 0;
        final minute = int.tryParse(parts[1].trim()) ?? 0;
        if (isPm && hour < 12) hour += 12;
        if (isAm && hour == 12) hour = 0;
        return hour * 60 + minute;
      }
    } catch (_) {}
    return 0;
  }

  static TimeOfDay parseTimeOfDay(String timeStr) {
    final totalMinutes = parseTimeToMinutes(timeStr);
    return TimeOfDay(hour: (totalMinutes ~/ 60) % 24, minute: totalMinutes % 60);
  }
}
