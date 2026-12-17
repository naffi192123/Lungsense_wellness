import 'package:flutter/material.dart';
import '../di/injection_container.dart';
import '../network/api_client.dart';
import '../theme/app_colors.dart';
import 'notification_preferences.dart';
import 'notification_service.dart';

/// Reusable Daily Check-in notification settings card (ON/OFF toggle + time picker).
/// Used in both [ProfilePage] and [OnboardingPage].
class NotificationSettingsCard extends StatefulWidget {
  final String? userId;
  final bool Function()? isCheckinCompletedToday;
  final bool showSectionHeader;
  final EdgeInsetsGeometry? margin;

  const NotificationSettingsCard({
    super.key,
    this.userId,
    this.isCheckinCompletedToday,
    this.showSectionHeader = true,
    this.margin,
  });

  @override
  State<NotificationSettingsCard> createState() =>
      _NotificationSettingsCardState();
}

class _NotificationSettingsCardState extends State<NotificationSettingsCard> {
  bool _isEnabled = false;
  TimeOfDay _reminderTime = const TimeOfDay(
    hour: NotificationPreferences.defaultHour,
    minute: NotificationPreferences.defaultMinute,
  );
  String? _loadedUserId;
  bool _isBusy = false;

  String? get _effectiveUserId {
    if (widget.userId != null && widget.userId!.isNotEmpty) {
      return widget.userId;
    }
    if (sl.isRegistered<ApiClient>()) {
      return sl<ApiClient>().userId;
    }
    return null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = _effectiveUserId;
    if (userId != _loadedUserId || _loadedUserId == null) {
      _loadedUserId = userId;
      _loadPreferences(userId);
    }
  }

  @override
  void didUpdateWidget(covariant NotificationSettingsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final userId = _effectiveUserId;
    if (userId != _loadedUserId) {
      _loadedUserId = userId;
      _loadPreferences(userId);
    }
  }

  void _loadPreferences(String? userId) {
    if (!sl.isRegistered<NotificationPreferences>()) return;
    final prefs = sl<NotificationPreferences>();
    setState(() {
      _isEnabled = prefs.isEnabled(userId);
      _reminderTime = prefs.getReminderTime(userId);
    });
  }

  Future<void> _onToggleChanged(bool value) async {
    if (_isBusy) return;
    if (!sl.isRegistered<NotificationPreferences>() ||
        !sl.isRegistered<NotificationService>()) {
      return;
    }

    final prefs = sl<NotificationPreferences>();
    final service = sl<NotificationService>();
    final userId = _effectiveUserId;

    setState(() => _isBusy = true);
    try {
      if (value) {
        final granted = await service.requestPermission();
        if (!granted) {
          await prefs.setEnabled(userId, false);
          if (mounted) {
            setState(() => _isEnabled = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text(
                  'Notification permission is required for daily reminders.',
                ),
                action: SnackBarAction(
                  label: 'Open Settings',
                  onPressed: () {
                    service.openNotificationSettings();
                  },
                ),
              ),
            );
          }
          return;
        }

        await prefs.setEnabled(userId, true);
        final completedToday = widget.isCheckinCompletedToday?.call() ?? false;
        await service.scheduleDailyReminder(
          time: _reminderTime,
          skipToday: completedToday,
        );

        if (mounted) {
          setState(() => _isEnabled = true);
          final formatted = _formatTime(context, _reminderTime);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                completedToday
                    ? 'Daily reminder set for $formatted starting tomorrow.'
                    : 'Daily reminder set for $formatted.',
              ),
            ),
          );
        }
      } else {
        await prefs.setEnabled(userId, false);
        await service.cancelDailyReminder();
        if (mounted) {
          setState(() => _isEnabled = false);
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _pickReminderTime() async {
    if (!sl.isRegistered<NotificationPreferences>() ||
        !sl.isRegistered<NotificationService>()) {
      return;
    }

    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
    );
    if (picked == null || !mounted) return;

    final prefs = sl<NotificationPreferences>();
    final service = sl<NotificationService>();
    final userId = _effectiveUserId;

    await prefs.setReminderTime(userId, picked);
    setState(() => _reminderTime = picked);

    if (_isEnabled) {
      final completedToday = widget.isCheckinCompletedToday?.call() ?? false;
      await service.scheduleDailyReminder(
        time: picked,
        skipToday: completedToday,
      );
      if (mounted) {
        final formatted = _formatTime(context, picked);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              completedToday
                  ? 'Reminder updated to $formatted starting tomorrow.'
                  : 'Reminder updated to $formatted.',
            ),
          ),
        );
      }
    }
  }

  String _formatTime(BuildContext context, TimeOfDay time) {
    final localizations = MaterialLocalizations.of(context);
    return localizations.formatTimeOfDay(time, alwaysUse24HourFormat: false);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: widget.margin ?? EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showSectionHeader)
            const Padding(
              padding: EdgeInsets.only(left: 4.0, bottom: 8.0),
              child: Text(
                'NOTIFICATIONS',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          Container(
            decoration: BoxDecoration(
              color: widget.showSectionHeader
                  ? AppColors.surface
                  : AppColors.background,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: AppColors.border),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16.0),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.notifications_outlined,
                      color: AppColors.secondary,
                      size: 22,
                    ),
                    title: const Text(
                      'Daily Check-in Reminder',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                        color: AppColors.text,
                      ),
                    ),
                    subtitle: const Text(
                      'Get a daily reminder to complete your 3-step check-in',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    trailing: Switch(
                      value: _isEnabled,
                      onChanged: _isBusy ? null : _onToggleChanged,
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.supportingGreen,
                    ),
                  ),
                  if (_isEnabled) ...[
                    const Divider(color: AppColors.border, height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.access_time_rounded,
                        color: AppColors.secondary,
                        size: 22,
                      ),
                      title: const Text(
                        'Reminder Time',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                          color: AppColors.text,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatTime(context, _reminderTime),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                              color: AppColors.supportingGreen,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.border,
                          ),
                        ],
                      ),
                      onTap: _pickReminderTime,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
