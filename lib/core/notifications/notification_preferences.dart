import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Persists per-user Daily Check-in notification preferences in Hive.
class NotificationPreferences {
  final Box _box;

  static const String _enabledPrefix = 'daily_reminder_enabled_';
  static const String _hourPrefix = 'daily_reminder_hour_';
  static const String _minutePrefix = 'daily_reminder_minute_';

  static const int defaultHour = 9;
  static const int defaultMinute = 0;

  NotificationPreferences(this._box);

  String _scope(String? userId) {
    final trimmed = userId?.trim();
    return (trimmed != null && trimmed.isNotEmpty) ? trimmed : 'default';
  }

  bool isEnabled(String? userId) {
    final key = '$_enabledPrefix${_scope(userId)}';
    return _box.get(key, defaultValue: false) as bool;
  }

  Future<void> setEnabled(String? userId, bool enabled) async {
    final key = '$_enabledPrefix${_scope(userId)}';
    await _box.put(key, enabled);
  }

  TimeOfDay getReminderTime(String? userId) {
    final scope = _scope(userId);
    final hour = (_box.get('$_hourPrefix$scope', defaultValue: defaultHour) as int)
        .clamp(0, 23);
    final minute =
        (_box.get('$_minutePrefix$scope', defaultValue: defaultMinute) as int)
            .clamp(0, 59);
    return TimeOfDay(hour: hour, minute: minute);
  }

  Future<void> setReminderTime(String? userId, TimeOfDay time) async {
    final scope = _scope(userId);
    await _box.put('$_hourPrefix$scope', time.hour);
    await _box.put('$_minutePrefix$scope', time.minute);
  }
}
