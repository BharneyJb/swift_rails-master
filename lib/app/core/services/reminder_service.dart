import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../data/models/trip.dart';
import '../utils/formatters.dart';

/// Has the phone remind the passenger an hour before each train they paid for.
/// The phone does this itself: no server or push service is involved.
class ReminderService extends GetxService {
  static const before = Duration(hours: 1);

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<ReminderService> init() async {
    if (kIsWeb) return this;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          // Permission is asked for when there is first something to remind of
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('Reminders are not available: $e');
    }
    return this;
  }

  /// The trips that still need a reminder.
  static List<Trip> due(Iterable<Trip> trips, DateTime now) => [
        for (final trip in trips)
          if (trip.status.isPaid &&
              trip.departure != null &&
              trip.departure!.subtract(before).isAfter(now))
            trip,
      ];

  /// Replaces every reminder with ones that match [trips].
  Future<void> sync(List<Trip> trips) async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      final upcoming = due(trips, DateTime.now());
      if (upcoming.isEmpty) return;
      await _askPermission();
      for (final trip in upcoming) {
        await _plugin.zonedSchedule(
          id: trip.id as int,
          title: 'Your train to ${trip.to} leaves in an hour',
          body: '${Fmt.time(trip.departure)} from ${trip.from}',
          // An exact moment, so the phone's time zone doesn't matter
          scheduledDate:
              tz.TZDateTime.from(trip.departure!.subtract(before), tz.UTC),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails('trips', 'Trip reminders',
                importance: Importance.high),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (e) {
      debugPrint('Could not set reminders: $e');
    }
  }

  Future<void> clear() => sync(const []);

  Future<void> _askPermission() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, sound: true);
  }
}
