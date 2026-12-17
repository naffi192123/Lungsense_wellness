import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/notifications/notification_preferences.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../dashboard/presentation/bloc/wellness_bloc.dart';
import '../../../history/presentation/bloc/history_bloc.dart';
import '../../../doctor_links/presentation/bloc/doctor_links_bloc.dart';
import '../../../doctor_links/presentation/bloc/doctor_links_state.dart';
import '../../../doctor_links/presentation/widgets/doctor_link_widgets.dart';

/// Page showing user settings, profile variables, and session logging out options.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthUnauthenticated) {
          context.go('/login');
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Column(
              children: [
                // Header (Profile Card)
                _buildProfileHeader(context),
                const SizedBox(height: 24),

                // Account Settings Group
                _buildSettingsGroup(
                  context,
                  title: 'ACCOUNT MANAGEMENT',
                  items: [
                    _SettingsItem(Icons.edit_outlined, 'Edit Profile', route: '/edit-profile'),
                    _SettingsItem(Icons.password_rounded, 'Change Password', route: '/change-password'),
                  ],
                ),
                const SizedBox(height: 16),

                // Doctor Connections Group (LungSense Pro Integration)
                _buildDoctorConnectionsGroup(context),
                const SizedBox(height: 16),

                // Notifications Settings Group
                const _NotificationSettingsSection(),
                const SizedBox(height: 16),

                // Settings Group
                _buildSettingsGroup(
                  context,
                  title: 'SETTINGS & SUPPORT',
                  items: [
                    _SettingsItem(Icons.description_outlined, 'Terms of Use', route: '/terms-of-use'),
                    _SettingsItem(Icons.privacy_tip_outlined, 'Privacy Policy', route: '/privacy-policy'),
                    _SettingsItem(Icons.mail_outline_rounded, 'Contact Us', route: '/contact-us'),
                  ],
                ),
                const SizedBox(height: 32),

                // Logout Button
                _buildLogoutButton(context),
                const SizedBox(height: 24),

                // App Version info
                Text(
                  'Version 1.0.1 (Build 3)',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary.withOpacity(0.6),
                        fontSize: 12,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    // cachedName comes from GET /profile (via ApiClient.updateUserName)
    final cachedName = sl<ApiClient>().userName;
    final cachedEmail = sl<ApiClient>().userEmail;

    String email = cachedEmail ?? 'user@example.com';
    // Priority: Profile API name (cachedName) > AuthBloc state name > email prefix
    String displayName = (cachedName != null && cachedName.isNotEmpty) ? cachedName : 'User';

    if (authState is AuthAuthenticated) {
      email = authState.user.email;
      // If the profile API has already populated a name, prefer it;
      // otherwise fall back to the name stored in the auth token.
      if (cachedName != null && cachedName.isNotEmpty) {
        displayName = cachedName;
      } else if (authState.user.name != null && authState.user.name!.isNotEmpty) {
        displayName = authState.user.name!;
      } else {
        displayName = email.split('@').first;
      }
    }

    return Column(
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              height: 100,
              width: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 3),
              ),
              child: const CircleAvatar(
                radius: 46,
                backgroundColor: AppColors.border,
                child: Icon(Icons.person_rounded, size: 54, color: AppColors.primary),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
              decoration: BoxDecoration(
                color: AppColors.supportingGreen,
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: const Text(
                'PRO',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.surface),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          displayName,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          email,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
        ),
      ],
    );
  }

  Widget _buildDoctorConnectionsGroup(BuildContext context) {
    Widget buildTile(int incomingCount) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 4.0, bottom: 8.0),
            child: Text(
              'CARE & SHARING',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: AppColors.border),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16.0),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: const Icon(
                  Icons.medical_services_outlined,
                  color: AppColors.supportingGreen,
                  size: 22,
                ),
                title: const Text(
                  'Doctor Connections',
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                    color: AppColors.text,
                  ),
                ),
                subtitle: Text(
                  incomingCount > 0
                      ? '$incomingCount pending doctor request${incomingCount == 1 ? '' : 's'}'
                      : 'Manage data sharing with LungSense Pro doctors',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: incomingCount > 0
                        ? AppColors.error
                        : AppColors.textSecondary,
                    fontWeight: incomingCount > 0
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (incomingCount > 0) ...[
                      PendingCountBadge(count: incomingCount),
                      const SizedBox(width: 6),
                    ],
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.border,
                    ),
                  ],
                ),
                onTap: () => context.push('/doctor-connections'),
              ),
            ),
          ),
        ],
      );
    }

    if (!sl.isRegistered<DoctorLinksBloc>()) {
      return buildTile(0);
    }

    return BlocBuilder<DoctorLinksBloc, DoctorLinksState>(
      bloc: sl<DoctorLinksBloc>(),
      builder: (context, state) => buildTile(state.incomingPendingCount),
    );
  }

  Widget _buildSettingsGroup(
    BuildContext context, {
    required String title,
    required List<_SettingsItem> items,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
          child: Text(
            title,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: AppColors.border),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16.0),
            clipBehavior: Clip.antiAlias,
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (context, index) => const Divider(color: AppColors.border, height: 1),
              itemBuilder: (context, index) {
                final item = items[index];
                return ListTile(
                  leading: Icon(item.icon, color: AppColors.secondary, size: 22),
                  title: Text(
                    item.title,
                    style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: AppColors.text),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.border),
                  onTap: () {
                    if (item.route != null) {
                      context.push(item.route!);
                    }
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLogoutButton(BuildContext context) {
    return GestureDetector(
      onTap: () {
        context.read<AuthBloc>().add(const AuthLogoutEvent());
      },
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          color: AppColors.error.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(color: AppColors.error.withOpacity(0.3)),
        ),
        alignment: Alignment.center,
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.logout_rounded, color: AppColors.error, size: 20),
            SizedBox(width: 8),
            Text(
              'Logout',
              style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.error, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsItem {
  final IconData icon;
  final String title;
  final String? route;

  _SettingsItem(this.icon, this.title, {this.route});
}

class _NotificationSettingsSection extends StatefulWidget {
  const _NotificationSettingsSection();

  @override
  State<_NotificationSettingsSection> createState() =>
      _NotificationSettingsSectionState();
}

class _NotificationSettingsSectionState
    extends State<_NotificationSettingsSection> {
  bool _isEnabled = false;
  TimeOfDay _reminderTime = const TimeOfDay(
    hour: NotificationPreferences.defaultHour,
    minute: NotificationPreferences.defaultMinute,
  );
  String? _loadedUserId;
  bool _isBusy = false;

  String? get _currentUserId {
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated && authState.user.id.isNotEmpty) {
      return authState.user.id;
    }
    if (sl.isRegistered<ApiClient>()) {
      return sl<ApiClient>().userId;
    }
    return null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = _currentUserId;
    if (userId != _loadedUserId || _loadedUserId == null) {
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

  bool _isCheckinCompletedToday() {
    final now = DateTime.now();
    bool isSameDay(DateTime a, DateTime b) =>
        a.year == b.year && a.month == b.month && a.day == b.day;

    bool hasTodayLog = false;
    bool hasTodayCough = false;
    bool hasTodayBreathing = false;

    try {
      final wState = context.read<WellnessBloc>().state;
      hasTodayLog =
          wState.dailyLogs.any((l) => isSameDay(l.timestamp.toLocal(), now));
      hasTodayCough = wState.audioAnalyses.any((a) =>
          a.type.toLowerCase().contains('cough') &&
          a.status.toLowerCase() == 'complete' &&
          isSameDay(a.timestamp.toLocal(), now));
      hasTodayBreathing = wState.audioAnalyses.any((a) =>
          a.type.toLowerCase().contains('breath') &&
          a.status.toLowerCase() == 'complete' &&
          isSameDay(a.timestamp.toLocal(), now));
    } catch (_) {}

    if (sl.isRegistered<HistoryBloc>()) {
      final hState = sl<HistoryBloc>().state;
      for (final entry in hState.entries) {
        for (final r in entry.records) {
          if (isSameDay(r.timestamp.toLocal(), now) &&
              r.status.toLowerCase() == 'complete') {
            final t = r.type.toLowerCase();
            if (t.contains('cough')) hasTodayCough = true;
            if (t.contains('breath')) hasTodayBreathing = true;
            if (t.contains('symptom')) hasTodayLog = true;
          }
        }
      }
    }

    return hasTodayLog && hasTodayCough && hasTodayBreathing;
  }

  Future<void> _onToggleChanged(bool value) async {
    if (_isBusy) return;
    if (!sl.isRegistered<NotificationPreferences>() ||
        !sl.isRegistered<NotificationService>()) {
      return;
    }

    final prefs = sl<NotificationPreferences>();
    final service = sl<NotificationService>();
    final userId = _currentUserId;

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
        final completedToday = _isCheckinCompletedToday();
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
    final userId = _currentUserId;

    await prefs.setReminderTime(userId, picked);
    setState(() => _reminderTime = picked);

    if (_isEnabled) {
      final completedToday = _isCheckinCompletedToday();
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
            color: AppColors.surface,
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
    );
  }
}
