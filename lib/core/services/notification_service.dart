import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../../domain/models/task_model.dart';
import '../../domain/models/user_settings_model.dart';
import '../utils/date_time_utils.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  @visibleForTesting
  static bool disableInTests = false;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  final StreamController<String> _tapController =
      StreamController<String>.broadcast();
  Stream<String> get onNotificationTap => _tapController.stream;

  String? _pendingInitialPayload;
  bool _initialized = false;
  Future<void>? _initFuture;

  static const int _morningSummaryId = 900001;
  static const int _nightReviewId = 900002;
  static const int _testNotificationId = 900003;

  static const String nightReviewPayload = 'night_review';

  Future<void> init() async {
    if (_initialized || disableInTests) return;
    if (_initFuture != null) {
      await _initFuture;
      return;
    }
    _initFuture = _doInit();
    await _initFuture;
  }

  Future<void> _doInit() async {

    try {
      tz_data.initializeTimeZones();
      _configureLocalTimeZone();

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      );

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) {
            _pendingInitialPayload = payload;
            _tapController.add(payload);
          }
        },
      );

      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails != null &&
          launchDetails.didNotificationLaunchApp &&
          launchDetails.notificationResponse?.payload != null) {
        _pendingInitialPayload = launchDetails.notificationResponse!.payload;
      }

      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService init skipped: $e');
    }
  }

  String? consumePendingPayload() {
    final p = _pendingInitialPayload;
    _pendingInitialPayload = null;
    return p;
  }

  void _configureLocalTimeZone() {
    try {
      final offset = DateTime.now().timeZoneOffset;
      if (offset == const Duration(hours: 5)) {
        tz.setLocalLocation(tz.getLocation('Asia/Karachi'));
        return;
      }
      for (final entry in tz.timeZoneDatabase.locations.entries) {
        if (entry.value.currentTimeZone.offset == offset) {
          tz.setLocalLocation(entry.value);
          return;
        }
      }
      tz.setLocalLocation(tz.UTC);
    } catch (_) {
      try {
        tz.setLocalLocation(tz.UTC);
      } catch (_) {}
    }
  }

  Future<bool> requestPermissions() async {
    if (disableInTests) return true;
    await init();
    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidImpl != null) {
        final granted = await androidImpl.requestNotificationsPermission();
        await androidImpl.requestExactAlarmsPermission();
        return granted ?? true;
      }
    } catch (e) {
      debugPrint('NotificationService requestPermissions error: $e');
    }
    return true;
  }

  int _taskNotificationId(String taskId) {
    int hash = 0;
    for (final code in taskId.codeUnits) {
      hash = (hash * 31 + code) & 0x7FFFFFFF;
    }
    return hash == 0 ? 1 : (hash % 800000) + 1000;
  }

  String? _rawSoundNameFor(String ringtone) {
    switch (ringtone) {
      case 'Gentle Bell':
        return 'gentle_bell';
      case 'Soft Chime':
        return 'soft_chime';
      case 'Morning Bird':
        return 'morning_bird';
      case 'Peaceful Ripple':
        return 'peaceful_ripple';
      default:
        return null; // System default
    }
  }

  NotificationDetails _buildDetails(
    UserSettings settings,
    String category, {
    String? bigText,
    String? bigTitle,
  }) {
    final playSound = settings.soundEnabled && !settings.silentMode;
    final enableVibration = settings.vibrationEnabled && !settings.silentMode;
    final rawSound = playSound ? _rawSoundNameFor(settings.customRingtone) : null;
    final soundTag = rawSound ?? 'sys';

    // Distinct channel IDs ensure Android updates sound, vibration, silent & custom ringtone cleanly.
    final channelId = settings.silentMode
        ? 'ourday_${category}_silent'
        : 'ourday_${category}_${playSound ? "s1" : "s0"}_${enableVibration ? "v1" : "v0"}_$soundTag';

    final channelName = settings.silentMode
        ? 'Ourday Silent Reminders'
        : 'Ourday Task & Routine Reminders';

    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: 'Daily tasks and routine reminders for Ourday',
      importance: settings.silentMode ? Importance.low : Importance.max,
      priority: settings.silentMode ? Priority.low : Priority.high,
      playSound: playSound,
      sound: rawSound != null
          ? RawResourceAndroidNotificationSound(rawSound)
          : null,
      enableVibration: enableVibration,
      silent: settings.silentMode,
      icon: '@mipmap/ic_launcher',
      styleInformation: bigText != null
          ? BigTextStyleInformation(
              bigText,
              contentTitle: bigTitle,
            )
          : null,
    );

    const darwinDetails = DarwinNotificationDetails();
    return NotificationDetails(android: androidDetails, iOS: darwinDetails);
  }

  Future<void> _scheduleZonedSafe({
    required int id,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails details,
    required String title,
    required String body,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        title: title,
        body: body,
        payload: payload,
        matchDateTimeComponents: matchDateTimeComponents,
      );
    } catch (_) {
      try {
        await _plugin.zonedSchedule(
          id: id,
          scheduledDate: scheduledDate,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: title,
          body: body,
          payload: payload,
          matchDateTimeComponents: matchDateTimeComponents,
        );
      } catch (e) {
        debugPrint('NotificationService schedule error: $e');
      }
    }
  }

  Future<void> scheduleTaskReminder(
      TaskItem task, UserSettings settings) async {
    if (disableInTests) return;
    await init();
    if (!_initialized) return;

    final id = _taskNotificationId(task.id);
    await _plugin.cancel(id: id);

    if (task.deleted ||
        task.isDone ||
        task.reminderMinutes < 0 ||
        !settings.notificationsEnabled) {
      return;
    }

    final taskDate = DateTimeUtils.parseStorageDate(task.date);
    final timeOfDay = DateTimeUtils.parseTimeOfDay(task.time);
    final taskDateTime = DateTime(
      taskDate.year,
      taskDate.month,
      taskDate.day,
      timeOfDay.hour,
      timeOfDay.minute,
    );

    final reminderTime =
        taskDateTime.subtract(Duration(minutes: task.reminderMinutes));
    if (!reminderTime.isAfter(DateTime.now())) {
      return;
    }

    final tzTime = tz.TZDateTime.from(reminderTime, tz.local);
    final details = _buildDetails(settings, 'tasks');
    final body = task.reminderMinutes > 0
        ? 'Starts in ${task.reminderMinutes} min (${task.time})'
        : 'Scheduled for now (${task.time})';

    await _scheduleZonedSafe(
      id: id,
      scheduledDate: tzTime,
      details: details,
      title: task.title,
      body: body,
      payload: 'task:${task.id}',
    );
  }

  Future<void> cancelTaskReminder(String taskId) async {
    if (disableInTests || !_initialized) return;
    try {
      await _plugin.cancel(id: _taskNotificationId(taskId));
    } catch (_) {}
  }

  /// Schedules ONE morning summary notification listing today's tasks + ONE night review reminder.
  Future<void> rescheduleRoutineReminders(
    UserSettings settings, {
    List<TaskItem> todayPendingTasks = const [],
  }) async {
    if (disableInTests) return;
    await init();
    if (!_initialized) return;

    await _plugin.cancel(id: _morningSummaryId);
    await _plugin.cancel(id: _nightReviewId);

    if (!settings.notificationsEnabled) return;

    final now = DateTime.now();

    // Build ONE morning summary notification listing today's tasks
    final count = todayPendingTasks.length;
    final String morningTitle = count > 0
        ? 'Ourday Morning Summary ($count tasks today) ☀️'
        : 'Good Morning from Ourday ☀️';

    String morningShortBody;
    String morningExpandedBody;
    if (count == 0) {
      morningShortBody =
          'No pending tasks yet — open Ourday to plan a peaceful day.';
      morningExpandedBody = morningShortBody;
    } else {
      final preview = todayPendingTasks
          .take(4)
          .map((t) => '• ${t.time} — ${t.title}')
          .join('\n');
      final extra = count > 4 ? '\n+ ${count - 4} more task(s) in Ourday' : '';
      morningShortBody =
          'Today: ${todayPendingTasks.take(2).map((t) => t.title).join(', ')}${count > 2 ? ' +${count - 2} more' : ''}';
      morningExpandedBody = '$preview$extra';
    }

    final morningDetails = _buildDetails(
      settings,
      'routine',
      bigText: morningExpandedBody,
      bigTitle: morningTitle,
    );

    final morningTod =
        DateTimeUtils.parseTimeOfDay(settings.morningSummaryTime);
    var morningDt = DateTime(
        now.year, now.month, now.day, morningTod.hour, morningTod.minute);
    if (!morningDt.isAfter(now)) {
      morningDt = morningDt.add(const Duration(days: 1));
    }
    await _scheduleZonedSafe(
      id: _morningSummaryId,
      scheduledDate: tz.TZDateTime.from(morningDt, tz.local),
      details: morningDetails,
      title: morningTitle,
      body: morningShortBody,
      payload: 'today',
      matchDateTimeComponents: DateTimeComponents.time,
    );

    // Night Review Reminder -> opens NightReviewScreen when tapped
    final nightDetails = _buildDetails(settings, 'routine');
    final nightTod = DateTimeUtils.parseTimeOfDay(settings.nightReminderTime);
    var nightDt =
        DateTime(now.year, now.month, now.day, nightTod.hour, nightTod.minute);
    if (!nightDt.isAfter(now)) {
      nightDt = nightDt.add(const Duration(days: 1));
    }
    await _scheduleZonedSafe(
      id: _nightReviewId,
      scheduledDate: tz.TZDateTime.from(nightDt, tz.local),
      details: nightDetails,
      title: 'Night Review Time 🌙',
      body: 'Tap to review your day in Ourday and save your reflection.',
      payload: nightReviewPayload,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> syncAllForUser(
      List<TaskItem> tasks, UserSettings settings) async {
    if (disableInTests) return;
    await init();
    if (!_initialized) return;

    final todayKey = DateTimeUtils.todayStorageDate();
    final todayPending =
        tasks.where((t) => t.date == todayKey && !t.isDone && !t.deleted).toList();

    await rescheduleRoutineReminders(settings, todayPendingTasks: todayPending);
    for (final task in tasks) {
      await scheduleTaskReminder(task, settings);
    }
  }

  Future<void> showTestNotification(UserSettings settings) async {
    if (disableInTests) return;
    await init();
    if (!_initialized) return;

    await requestPermissions();
    final details = _buildDetails(settings, 'test');
    await _plugin.show(
      id: _testNotificationId,
      title: 'Ourday Reminder Test 🔔',
      body: settings.silentMode
          ? 'Silent banner is working properly.'
          : 'Reminders are active (${settings.customRingtone}).',
      notificationDetails: details,
      payload: 'today',
    );
  }

  Future<void> showInstantNotification({
    required int id,
    required String title,
    required String body,
    String payload = 'today',
  }) async {
    if (disableInTests) return;
    await init();
    if (!_initialized) return;

    const androidDetails = AndroidNotificationDetails(
      'ourday_social_channel',
      'Messages & Assigned Tasks',
      channelDescription: 'Alerts for direct messages and assigned tasks',
      importance: Importance.high,
      priority: Priority.high,
    );
    const darwinDetails = DarwinNotificationDetails();
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
      ),
      payload: payload,
    );
  }
}
