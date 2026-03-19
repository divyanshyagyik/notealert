import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/note_entry.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const _channelId = 'note_alerts';
  static const _channelName = 'Note Alerts';
  static const _channelDesc = 'Reminders for your saved notes';

  Future<void> init() async {
    // flutter_local_notifications is not supported on web
    if (kIsWeb) return;

    // ── Timezone: must read device timezone BEFORE scheduling ──────────────
    tz.initializeTimeZones();
    final String deviceTimeZone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(deviceTimeZone));
    // ────────────────────────────────────────────────────────────────────────

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: androidSettings, iOS: iosSettings),
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Create Android notification channel
    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDesc,
      importance: Importance.high,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);

    // Request Android 13+ notification permission
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();

    // Request exact-alarm permission on Android 12+ (shows system dialog)
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestExactAlarmsPermission();
  }

  void _onNotificationTap(NotificationResponse response) {
    // Payload is the note ID — handled by the app navigation layer
    final noteId = response.payload;
    debugPrint('Notification tapped, noteId: $noteId');
  }

  Future<void> scheduleNoteReminder(NoteEntry note) async {
    if (kIsWeb) return; // Not supported on web
    if (note.reminderTime == null || note.id == null) return;

    try {
      final scheduledDate = tz.TZDateTime.from(note.reminderTime!, tz.local);
      if (scheduledDate.isBefore(tz.TZDateTime.now(tz.local))) {
        debugPrint(
          '[NotificationService] Skipped past reminder for note ${note.id} '
          '(${note.reminderTime} is before now)',
        );
        return;
      }

      final urgencyEmoji = note.urgency.emoji;
      final categoryEmoji = note.category.emoji;

      await _plugin.zonedSchedule(
        _noteIdToInt(note.id!),
        '$urgencyEmoji ${note.title}',
        '$categoryEmoji ${note.content.length > 80 ? note.content.substring(0, 80) + '…' : note.content}',
        scheduledDate,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: _channelDesc,
            importance: Importance.high,
            priority: Priority.high,
            actions: [
              const AndroidNotificationAction('done', '✅ Done'),
              const AndroidNotificationAction('snooze', '⏰ Snooze 1h'),
            ],
          ),
          iOS: const DarwinNotificationDetails(categoryIdentifier: 'NOTE_ALERT'),
        ),
        payload: note.id,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      debugPrint(
        '[NotificationService] Scheduled reminder for note ${note.id} at $scheduledDate',
      );
    } catch (e, stack) {
      debugPrint('[NotificationService] ERROR scheduling reminder: $e\n$stack');
    }
  }

  Future<void> cancelNotification(String noteId) async {
    if (kIsWeb) return; // Not supported on web
    await _plugin.cancel(_noteIdToInt(noteId));
  }

  Future<void> showEngagementNotification() async {
    if (kIsWeb) return; // Not supported on web
    await _plugin.show(
      0,
      '👋 You have pending notes!',
      'Open NoteAlert and check what\'s waiting for you.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
    );
  }

  Future<void> showImmediateNotification(String title, String body) async {
    if (kIsWeb) return; // Not supported on web
    await _plugin.show(
      1,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  int _noteIdToInt(String noteId) {
    return noteId.hashCode.abs() % 100000;
  }
}

