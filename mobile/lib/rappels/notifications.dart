import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// Notification à montrer plus tard sur ce téléphone.
class Avis {
  const Avis({required this.quand, required this.titre, required this.texte});

  final DateTime quand;
  final String titre;
  final String texte;
}

abstract interface class Notifications {
  /// Demande l'autorisation. Rend `false` si elle est refusée.
  Future<bool> autoriser();

  /// Remplace tout ce qui était prévu.
  Future<void> programmer(List<Avis> avis);
}

class NotificationsTelephone implements Notifications {
  final _greffon = FlutterLocalNotificationsPlugin();
  late final Future<void> _pret = _greffon.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
  );

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'echeances',
      'Échéances',
      channelDescription: 'Avant et après la date limite des cotisations',
      styleInformation: BigTextStyleInformation(''),
    ),
    iOS: DarwinNotificationDetails(),
  );

  @override
  Future<bool> autoriser() async {
    await _pret;
    final android = _greffon
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    return await _greffon
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, sound: true) ??
        false;
  }

  @override
  Future<void> programmer(List<Avis> avis) async {
    await _pret;
    await _greffon.cancelAllPendingNotifications();
    for (final (id, a) in avis.indexed) {
      await _greffon.zonedSchedule(
        id: id,
        title: a.titre,
        body: a.texte,
        // L'heure est déjà celle du téléphone : UTC désigne le même instant.
        scheduledDate: tz.TZDateTime.from(a.quand, tz.UTC),
        notificationDetails: _details,
        // Quelques minutes d'écart suffisent, sans autorisation spéciale.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
