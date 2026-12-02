import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../core/constants/app_users.dart';
import '../../core/constants/asset_paths.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/prayer_card.dart';
import '../../domain/models/namaz_model.dart';
import '../../providers/app_providers.dart';

class NamazScreen extends ConsumerStatefulWidget {
  const NamazScreen({super.key});

  @override
  ConsumerState<NamazScreen> createState() => _NamazScreenState();
}

class _NamazScreenState extends ConsumerState<NamazScreen> {
  DateTime _selectedDate = DateTime.now();

  PrayerStatus _mapStatus(PrayerEntry entry) {
    if (entry.isDone) return PrayerStatus.completed;
    if (entry.isMissed) return PrayerStatus.missed;
    return PrayerStatus.none;
  }

  Future<void> _onTick(String userId, String dateKey, String prayerKey, PrayerEntry entry) async {
    final nextStatus = entry.isDone ? 'none' : 'completed';
    await ref.read(plannerActionsProvider).updatePrayerStatus(
          ownerUserId: userId,
          date: dateKey,
          prayerKey: prayerKey,
          status: nextStatus,
        );
  }

  Future<void> _onCross(String userId, String dateKey, String prayerKey, PrayerEntry entry) async {
    final nextStatus = entry.isMissed ? 'none' : 'missed';
    await ref.read(plannerActionsProvider).updatePrayerStatus(
          ownerUserId: userId,
          date: dateKey,
          prayerKey: prayerKey,
          status: nextStatus,
        );
  }

  Future<void> _editPrayerTime(
      String userId, String dateKey, String prayerKey, String currentTime) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: DateTimeUtils.parseTimeOfDay(currentTime),
    );
    if (picked != null && mounted) {
      await ref.read(plannerActionsProvider).updatePrayerTime(
            ownerUserId: userId,
            date: dateKey,
            prayerKey: prayerKey,
            newTime: picked.format(context),
          );
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _previousDay() {
    setState(() {
      _selectedDate = _selectedDate.subtract(const Duration(days: 1));
    });
  }

  void _nextDay() {
    setState(() {
      _selectedDate = _selectedDate.add(const Duration(days: 1));
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeUserId =
        ref.watch(authProvider).activeUserId ?? AppUsers.savairaUid;
    final dateKey = DateTimeUtils.toStorageDate(_selectedDate);
    final dateDisplay = DateFormat('EEE, d MMM yyyy').format(_selectedDate);

    final namazAsync =
        ref.watch(namazProvider((ownerUserId: activeUserId, date: dateKey)));

    return SafeArea(
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        children: [
          // Header with Clean Symmetrical Mosque Illustration at top right
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Namaz',
                      style: AppTypography.heading1,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'May Allah accept our prayers',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Opacity(
                opacity: 0.95,
                child: SvgPicture.asset(
                  AssetPaths.mosque,
                  width: 68,
                  height: 58,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Overflow-safe Date Selector Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.borderSubtle.withValues(alpha: 0.6),
              ),
              boxShadow: AppTheme.subtleShadow,
            ),
            child: Row(
              children: [
                IconButton(
                  constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.chevron_left_rounded, size: 22),
                  color: AppColors.primaryBlue,
                  onPressed: _previousDay,
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: _pickDate,
                    behavior: HitTestBehavior.opaque,
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.calendar_month_rounded,
                              size: 14,
                              color: AppColors.primaryBlue,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              dateDisplay,
                              style: AppTypography.caption.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textNavy,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.chevron_right_rounded, size: 22),
                  color: AppColors.primaryBlue,
                  onPressed: _nextDay,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 5 Prayer Cards from Persistent Repository
          namazAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (record) {
              final items = [
                (
                  key: 'fajr',
                  name: 'Fajr',
                  entry: record.fajr,
                  icon: Icons.wb_twilight_rounded,
                  bg: AppColors.pastelBlue,
                  fg: AppColors.iconBlue,
                ),
                (
                  key: 'zuhar',
                  name: 'Zuhar',
                  entry: record.zuhar,
                  icon: Icons.wb_sunny_rounded,
                  bg: AppColors.pastelYellow,
                  fg: AppColors.iconYellow,
                ),
                (
                  key: 'asar',
                  name: 'Asar',
                  entry: record.asar,
                  icon: Icons.sunny_snowing,
                  bg: AppColors.pastelOrange,
                  fg: AppColors.iconOrange,
                ),
                (
                  key: 'maghrib',
                  name: 'Maghrib',
                  entry: record.maghrib,
                  icon: Icons.nightlight_round,
                  bg: AppColors.pastelCoral,
                  fg: AppColors.iconCoral,
                ),
                (
                  key: 'isha',
                  name: 'Isha',
                  entry: record.isha,
                  icon: Icons.bedtime_rounded,
                  bg: AppColors.pastelPurple,
                  fg: AppColors.iconPurple,
                ),
              ];

              return Column(
                children: items.map((p) {
                  return PrayerCard(
                    name: p.name,
                    time: p.entry.time,
                    skyIcon: p.icon,
                    iconBg: p.bg,
                    iconFg: p.fg,
                    status: _mapStatus(p.entry),
                    onTickTap: () => _onTick(activeUserId, dateKey, p.key, p.entry),
                    onCrossTap: () => _onCross(activeUserId, dateKey, p.key, p.entry),
                    onTimeTap: () =>
                        _editPrayerTime(activeUserId, dateKey, p.key, p.entry.time),
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 14),

          // Overflow-safe Bottom Arabic Dua Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueLight.withValues(alpha: 0.7),
              borderRadius: AppTheme.cardBorderRadius,
              border: Border.all(
                color: AppColors.primaryBlueBorder.withValues(alpha: 0.6),
              ),
            ),
            child: Column(
              children: [
                const Text(
                  'اللهم تقبل منا',
                  style: AppTypography.arabicDua,
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        'May Allah accept our prayers',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyMuted.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryBlueDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Icon(
                      Icons.favorite,
                      size: 13,
                      color: AppColors.user2Heart,
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
