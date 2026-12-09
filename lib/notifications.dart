import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'models.dart';

/// Agenda a notificação de cada lembrete na data e hora escolhidas.
class Notifier {
  Notifier({this.describeSum});

  /// Texto da soma para o corpo da notificação.
  final String Function(SumCalc)? describeSum;

  final _plugin = FlutterLocalNotificationsPlugin();
  AndroidFlutterLocalNotificationsPlugin? _android;
  bool _ready = false;
  bool _exact = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'lembretes',
      'Lembretes',
      channelDescription: 'Avisos dos seus lembretes',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  /// FLAG_INSISTENT do Android: repete o som até a notificação ser
  /// aberta ou dispensada.
  static const _flagInsistent = 4;

  /// Canal próprio para alarme (no Android o som de um canal não muda
  /// depois de criado). Toca no volume de alarme, com o toque de alarme.
  static final _alarmDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'lembretes_alarme',
      'Lembretes com alarme',
      channelDescription: 'Lembretes que tocam como despertador',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      sound: const UriAndroidNotificationSound(
        'content://settings/system/alarm_alert',
      ),
      audioAttributesUsage: AudioAttributesUsage.alarm,
      enableVibration: true,
      additionalFlags: Int32List.fromList([_flagInsistent]),
    ),
  );

  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      _android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await _android?.requestNotificationsPermission();
      _exact = await _android?.canScheduleExactNotifications() ?? false;
      _ready = true;
    } catch (e) {
      debugPrint('Notificações indisponíveis: $e');
    }
  }

  /// Refaz todos os agendamentos a partir do estado atual.
  Future<void> rescheduleAll(List<Reminder> reminders) async {
    if (!_ready) return;
    await _plugin.cancelAll();
    final now = DateTime.now();
    var total = 0;
    for (final r in reminders) {
      if (!r.notify || r.isClosed) continue;
      final rep = r.repeat;
      if (rep == null) {
        if (r.when.isAfter(now)) await _schedule(r.notifId, r, r.when);
        continue;
      }
      // Intervalo que divide o dia (1h, 2h, 3h, 4h, 6h, 8h, 12h, 24h):
      // cada horário do dia se repete diariamente sozinho, para sempre.
      // Outros (ex.: 10 em 10 h): agenda os próximos avisos; a lista é
      // renovada sempre que o app abre ou um lembrete é salvo.
      final m = rep.interval.inMinutes;
      final daily = m >= 60 && 1440 % m == 0;
      final count = daily ? 1440 ~/ m : _maxPerRepeating;
      final times = r.nextOccurrences(now, count);
      for (var k = 0; k < times.length && total < _maxTotal; k++, total++) {
        await _schedule(_repeatId(r, k), r, times[k], daily: daily);
      }
    }
  }

  /// Android limita os alarmes por app (~500).
  static const _maxTotal = 400;
  static const _maxPerRepeating = 30;

  /// Ids dos avisos repetidos, separados dos ids simples (= notifId).
  static int _repeatId(Reminder r, int k) => 1000000 + r.notifId * 100 + k;

  Future<void> _schedule(
    int id,
    Reminder r,
    DateTime when, {
    bool daily = false,
  }) {
    return _plugin.zonedSchedule(
      id: id,
      title: r.title,
      body: _body(r),
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: r.alarm ? _alarmDetails : _details,
      androidScheduleMode: _exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: daily ? DateTimeComponents.time : null,
    );
  }

  String? _body(Reminder r) {
    final parts = [
      if (r.description.isNotEmpty) r.description,
      if (r.sum != null && describeSum != null) describeSum!(r.sum!),
    ];
    return parts.isEmpty ? null : parts.join('\n');
  }
}
