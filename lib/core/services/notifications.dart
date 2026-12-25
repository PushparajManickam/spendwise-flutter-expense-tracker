enum NoticeKind { payment, budget }

/// What a notification says. It has no amounts, because everybody can read a
/// locked screen.
typedef Notice = ({
  NoticeKind kind,

  /// The name of its group in the settings of the phone.
  String group,
  String title,
  String text,
});

typedef Reminder = ({DateTime at, Notice notice});

/// The notifications of the phone. They are an extra: everything they say is
/// also inside the app. So nothing here can fail for the caller.
abstract interface class Notifications {
  /// Connects a tap on a notification with [onOpen], also the tap that has
  /// started the app.
  Future<void> start(void Function() onOpen);

  /// Asks the user, unless they have answered before. False means that the
  /// phone will not show any.
  Future<bool> askPermission();

  Future<void> show(Notice notice);

  /// Takes back all planned reminders and plans these.
  Future<void> planReminders(List<Reminder> reminders);
}

/// For a system on which the app plans no reminders.
final class const NoNotifications() implements Notifications {
  @override
  Future<void> start(void Function() onOpen) async {}

  @override
  Future<bool> askPermission() async => false;

  @override
  Future<void> show(Notice notice) async {}

  @override
  Future<void> planReminders(List<Reminder> reminders) async {}
}
