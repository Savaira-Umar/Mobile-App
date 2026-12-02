import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_users.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/app_buttons.dart';
import '../../domain/models/user_settings_model.dart';
import '../../providers/app_providers.dart';

class NotificationSettingsScreen extends ConsumerWidget {
  final VoidCallback onBack;

  const NotificationSettingsScreen({
    super.key,
    required this.onBack,
  });

  Future<void> _save(WidgetRef ref, UserSettings updated) async {
    await ref.read(plannerActionsProvider).saveSettings(updated);
  }

  Future<void> _pickTime(
    BuildContext context,
    WidgetRef ref,
    UserSettings current,
    bool isMorning,
  ) async {
    final initial = DateTimeUtils.parseTimeOfDay(
      isMorning ? current.morningSummaryTime : current.nightReminderTime,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null && context.mounted) {
      final formatted = picked.format(context);
      await _save(
        ref,
        isMorning
            ? current.copyWith(morningSummaryTime: formatted)
            : current.copyWith(nightReminderTime: formatted),
      );
    }
  }

  void _showRingtonePicker(
    BuildContext context,
    WidgetRef ref,
    UserSettings current,
  ) {
    final ringtones = [
      'Default System Tone',
      'Gentle Bell',
      'Soft Chime',
      'Morning Bird',
      'Peaceful Ripple',
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Choose Notification Sound',
                style: AppTypography.heading3),
            const SizedBox(height: 12),
            ...ringtones.map(
              (tone) => ListTile(
                title: Text(tone, style: AppTypography.body),
                trailing: current.customRingtone == tone
                    ? const Icon(Icons.check_rounded,
                        color: AppColors.primaryBlue)
                    : null,
                onTap: () {
                  _save(ref, current.copyWith(customRingtone: tone));
                  Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeUserId =
        ref.watch(authProvider).activeUserId ?? AppUsers.savairaUid;
    final settingsAsync = ref.watch(settingsProvider(activeUserId));
    final now = DateTime.now();
    final settings = settingsAsync.valueOrNull ??
        UserSettings(
          id: 'settings_$activeUserId',
          ownerUserId: activeUserId,
          createdAt: now,
          updatedAt: now,
          updatedBy: activeUserId,
        );

    return Scaffold(
      backgroundColor: AppColors.bgGradientStart,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: onBack,
        ),
        title: const Text('Notification Settings'),
      ),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          children: [
            // Master Toggle Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryBlueLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications_active_rounded,
                      color: AppColors.primaryBlue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Allow Notifications',
                            style: AppTypography.heading3),
                        Text(
                          'Receive reminders for scheduled tasks',
                          style: AppTypography.caption,
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: settings.notificationsEnabled,
                    activeTrackColor: AppColors.primaryBlue,
                    onChanged: (val) async {
                      if (val) {
                        await NotificationService.instance.requestPermissions();
                      }
                      await _save(
                        ref,
                        settings.copyWith(notificationsEnabled: val),
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Sound, Vibration, Silent, Ringtone
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    value: settings.soundEnabled,
                    activeTrackColor: AppColors.primaryBlue,
                    title: const Text('Sound', style: AppTypography.body),
                    secondary: const Icon(Icons.volume_up_rounded,
                        color: AppColors.primaryBlue),
                    onChanged: settings.notificationsEnabled
                        ? (v) => _save(ref, settings.copyWith(soundEnabled: v))
                        : null,
                  ),
                  const Divider(
                      height: 1, indent: 56, color: AppColors.divider),
                  SwitchListTile.adaptive(
                    value: settings.vibrationEnabled,
                    activeTrackColor: AppColors.primaryBlue,
                    title: const Text('Vibration', style: AppTypography.body),
                    secondary: const Icon(Icons.vibration_rounded,
                        color: AppColors.primaryBlue),
                    onChanged: settings.notificationsEnabled
                        ? (v) =>
                            _save(ref, settings.copyWith(vibrationEnabled: v))
                        : null,
                  ),
                  const Divider(
                      height: 1, indent: 56, color: AppColors.divider),
                  SwitchListTile.adaptive(
                    value: settings.silentMode,
                    activeTrackColor: AppColors.primaryBlue,
                    title: const Text('Silent Notifications',
                        style: AppTypography.body),
                    subtitle: const Text(
                        'Show reminder banner without alert sound',
                        style: AppTypography.caption),
                    secondary: const Icon(Icons.notifications_off_outlined,
                        color: AppColors.primaryBlue),
                    onChanged: settings.notificationsEnabled
                        ? (v) => _save(ref, settings.copyWith(silentMode: v))
                        : null,
                  ),
                  const Divider(
                      height: 1, indent: 56, color: AppColors.divider),
                  ListTile(
                    leading: const Icon(Icons.music_note_rounded,
                        color: AppColors.primaryBlue),
                    title:
                        const Text('Custom Ringtone', style: AppTypography.body),
                    subtitle: Text(settings.customRingtone,
                        style: AppTypography.caption),
                    trailing: const Icon(Icons.chevron_right_rounded,
                        color: AppColors.textLight),
                    onTap: settings.notificationsEnabled
                        ? () => _showRingtonePicker(context, ref, settings)
                        : null,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Daily Routine Reminder Times Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Routine Reminders',
                      style: AppTypography.heading3),
                  const SizedBox(height: 14),

                  InkWell(
                    onTap: () => _pickTime(context, ref, settings, true),
                    child: Row(
                      children: [
                        const Icon(Icons.wb_sunny_rounded,
                            color: AppColors.iconOrange, size: 20),
                        const SizedBox(width: 10),
                        const Expanded(
                          child:
                              Text('Morning Summary', style: AppTypography.body),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlueLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            settings.morningSummaryTime,
                            style: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 24, color: AppColors.divider),

                  InkWell(
                    onTap: () => _pickTime(context, ref, settings, false),
                    child: Row(
                      children: [
                        const Icon(Icons.nightlight_round,
                            color: AppColors.iconPurple, size: 20),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text('Night Review Reminder',
                              style: AppTypography.body),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlueLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            settings.nightReminderTime,
                            style: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 24, color: AppColors.divider),

                  const Text('Default Task Reminder',
                      style: AppTypography.caption),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _buildOffsetChip(ref, settings, 'At task time', 0),
                      _buildOffsetChip(ref, settings, '5m before', 5),
                      _buildOffsetChip(ref, settings, '10m before', 10),
                      _buildOffsetChip(ref, settings, '15m before', 15),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            AppOutlineButton(
              label: 'Send Test Notification',
              icon: Icons.notifications_outlined,
              onPressed: () async {
                await NotificationService.instance
                    .showTestNotification(settings);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context)
                  ..clearSnackBars()
                  ..showSnackBar(
                    const SnackBar(
                      duration: Duration(seconds: 1),
                      content: Text('Test notification sent!'),
                      backgroundColor: AppColors.primaryBlue,
                    ),
                  );
              },
            ),

            const SizedBox(height: 16),

            // Phone Battery & Autostart Optimization Help Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.pastelYellow.withValues(alpha: 0.6),
                borderRadius: AppTheme.cardBorderRadius,
                border: Border.all(
                  color: AppColors.iconYellow.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.battery_charging_full_rounded,
                          color: AppColors.iconYellow, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text('Fix Notifications on My Phone',
                            style: AppTypography.heading3),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'To ensure reminders ring reliably even when your phone is sleeping:\n\n'
                    '• Tecno Spark 20C (HiOS): Open Phone Master > Auto-start Management > Enable "Ourday". In Battery Lab, set Battery Optimization to "Don\'t optimize".\n\n'
                    '• Samsung S21 Ultra: Open Settings > Apps > Ourday > Battery > Set to "Unrestricted". In Device Care > Battery > Background usage limits, add Ourday to "Never sleeping apps".',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textNavy,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildOffsetChip(
    WidgetRef ref,
    UserSettings current,
    String label,
    int minutes,
  ) {
    final isSelected = current.defaultReminderOffset == minutes;

    return GestureDetector(
      onTap: () => _save(ref, current.copyWith(defaultReminderOffset: minutes)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlue : AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.primaryBlue : AppColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.caption.copyWith(
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textNavy,
            fontSize: 11,
          ),
        ),
      ),
    );
  }
}
