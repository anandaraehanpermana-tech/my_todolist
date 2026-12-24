
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

// ============================================================
// TASK REMINDER SERVICE
// ============================================================

class TaskReminderService {
  TaskReminderService._();

  static final TaskReminderService instance =
      TaskReminderService._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  // ==========================================================
  // DETAIL NOTIFIKASI
  // ==========================================================

  static const NotificationDetails _notificationDetails =
      NotificationDetails(
    android: AndroidNotificationDetails(
      'task_reminder_channel',
      'Pengingat Tugas',
      channelDescription: 'Pengingat otomatis untuk tugas',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );

  // ==========================================================
  // INITIALISASI
  // ==========================================================

  Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    final timezoneInfo =
        await FlutterTimezone.getLocalTimezone();

    tz.setLocalLocation(
      tz.getLocation(timezoneInfo.identifier),
    );

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const iosSettings = DarwinInitializationSettings();

    const initializationSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      settings: initializationSettings,
    );

    _initialized = true;
  }

  // ==========================================================
  // IZIN NOTIFIKASI
  // ==========================================================

  Future<bool> requestPermission() async {
    await initialize();

    final android = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    final androidGranted =
        await android?.requestNotificationsPermission();

    final ios = _notifications
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();

    final iosGranted = await ios?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );

    return androidGranted ?? iosGranted ?? true;
  }

  // ==========================================================
  // ID NOTIFIKASI UNIK BERDASARKAN ID TUGAS
  // ==========================================================

  int _notificationId(String taskId) {
    var hash = 0x811C9DC5;

    for (final unit in taskId.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7FFFFFFF;
    }

    return hash == 0 ? 1 : hash;
  }

  // ==========================================================
  // JADWALKAN PENGINGAT TUGAS
  // ==========================================================

  Future<bool> scheduleReminder({
    required String taskId,
    required String taskTitle,
    required DateTime reminderAt,
    String? message,
  }) async {
    if (taskId.trim().isEmpty || taskTitle.trim().isEmpty) {
      throw ArgumentError('ID dan judul tugas wajib diisi.');
    }

    await initialize();

    // Jangan menjadwalkan waktu yang sudah lewat.
    if (!reminderAt.isAfter(DateTime.now())) {
      return false;
    }

    final granted = await requestPermission();

    if (!granted) {
      return false;
    }

    final scheduledDate = tz.TZDateTime.from(
      reminderAt,
      tz.local,
    );

    await _notifications.zonedSchedule(
      id: _notificationId(taskId),
      title: 'Pengingat Tugas',
      body: message ?? 'Jangan lupa menyelesaikan: $taskTitle',
      scheduledDate: scheduledDate,
      notificationDetails: _notificationDetails,
      androidScheduleMode:
          AndroidScheduleMode.inexactAllowWhileIdle,
      payload: taskId,
    );

    return true;
  }

  // ==========================================================
  // BATALKAN PENGINGAT SATU TUGAS
  // ==========================================================

  Future<void> cancelReminder(String taskId) async {
    await initialize();

    await _notifications.cancel(
      id: _notificationId(taskId),
    );
  }

  // ==========================================================
  // BATALKAN SEMUA PENGINGAT
  // ==========================================================

  Future<void> cancelAllReminders() async {
    await initialize();
    await _notifications.cancelAll();
  }

  // ==========================================================
  // LIHAT PENGINGAT YANG MASIH TERJADWAL
  // ==========================================================

  Future<List<PendingNotificationRequest>>
      getPendingReminders() async {
    await initialize();

    return _notifications.pendingNotificationRequests();
  }

  // ==========================================================
  // NOTIFIKASI TES
  // ==========================================================

  Future<void> showTestNotification() async {
    await initialize();

    await _notifications.show(
      id: 999999,
      title: 'Pengingat Tugas Aktif',
      body: 'Notification service berhasil dijalankan.',
      notificationDetails: _notificationDetails,
    );
  }
}
