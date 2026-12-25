import 'dart:developer';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:spendwise/core/services/notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// The only file that knows the plugin for notifications.
class PhoneNotifications implements Notifications {
  final _plugin = FlutterLocalNotificationsPlugin();

  /// Everything runs one after the other. Otherwise two plans could mix.
  Future<void> _last = Future.value();

  /// Without support, for example on a computer, there are none.
  static Notifications forThisSystem() => Platform.isAndroid || Platform.isIOS
      ? PhoneNotifications()
      : const NoNotifications();

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation();

  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation();

  @override
  Future<void> start(void Function() onOpen) => _run(() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        // The app asks later, when the user has a reason to say yes.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (_) => onOpen(),
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) onOpen();
  });

  @override
  Future<bool> askPermission() async {
    var isAllowed = false;
    await _run(() async {
      isAllowed =
          await _android?.requestNotificationsPermission() ??
          await _ios?.requestPermissions(alert: true, sound: true) ??
          false;
    });
    return isAllowed;
  }

  @override
  Future<void> show(Notice notice) => _run(
    () => _plugin.show(
      // Planned reminders have the numbers below 1000.
      id: 1000 + Object.hash(notice.title, notice.text) % 1000000,
      title: notice.title,
      body: notice.text,
      notificationDetails: _details(notice),
    ),
  );

  @override
  Future<void> planReminders(List<Reminder> reminders) => _run(() async {
    await _plugin.cancelAllPendingNotifications();
    for (final (id, (:at, :notice)) in reminders.indexed) {
      await _plugin.zonedSchedule(
        id: id,
        title: notice.title,
        body: notice.text,
        // A moment is the same in every time zone.
        scheduledDate: tz.TZDateTime.from(at, tz.UTC),
        notificationDetails: _details(notice),
        // May come some minutes late. An exact time needs a permission that
        // is meant for alarm clocks.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  });

  NotificationDetails _details(Notice notice) => NotificationDetails(
    android: AndroidNotificationDetails(notice.kind.name, notice.group),
    iOS: const DarwinNotificationDetails(),
  );

  /// The phone can refuse in many ways. The app goes on without.
  Future<void> _run(Future<void> Function() work) =>
      _last = _last.then((_) => work()).onError((error, stack) {
        log('Notification failed: ${error.runtimeType}', stackTrace: stack);
      });
}
