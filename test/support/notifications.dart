import 'package:spendwise/core/services/notifications.dart';

/// Remembers what the phone would have shown.
class FakeNotifications implements Notifications {
  bool isAllowed = true;
  int asked = 0;
  final List<Notice> shown = [];
  List<Reminder> planned = [];
  late void Function() tap;

  @override
  Future<void> start(void Function() onOpen) async => tap = onOpen;

  @override
  Future<bool> askPermission() async {
    asked++;
    return isAllowed;
  }

  @override
  Future<void> show(Notice notice) async => shown.add(notice);

  @override
  Future<void> planReminders(List<Reminder> reminders) async =>
      planned = reminders;
}
