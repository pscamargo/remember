import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'models.dart';
import 'notifications.dart';

final numFormat = NumberFormat.decimalPattern('pt_BR');
final dateFormat = DateFormat('dd/MM/yyyy', 'pt_BR');
final timeFormat = DateFormat('HH:mm', 'pt_BR');

String fmtNum(num n) => numFormat.format(n);

final _money = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');

String fmtMoney(num n) => _money.format(n);

/// Ex.: "R$ 280,00 · anterior R$ 250,00 (+12%)"
String describeCost(SumCalc s) {
  var text = fmtMoney(s.cost!);
  if (s.previousCost != null) {
    text += ' · anterior ${fmtMoney(s.previousCost!)}';
    final p = s.costChangePercent;
    if (p != null) {
      final sign = p > 0 ? '+' : '';
      text += ' ($sign${p.toStringAsFixed(0)}%)';
    }
  }
  return text;
}

String fmtWhen(DateTime d) =>
    '${dateFormat.format(d)} às ${timeFormat.format(d)}';

/// Ex.: "Km do carro: 58.200 + 8.000 = 66.200 km"
String describeSum(SumCalc s) {
  final unit = s.unit.isEmpty ? '' : ' ${s.unit}';
  final label = s.label.isEmpty ? '' : '${s.label}: ';
  return '$label${fmtNum(s.base)} + ${fmtNum(s.amount)} = ${fmtNum(s.result)}$unit';
}

/// Lê números no formato brasileiro: "58.200" = 58200, "1,5" = 1.5.
num? parseNum(String s) {
  final t = s.trim().replaceAll('.', '').replaceAll(',', '.');
  if (t.isEmpty) return null;
  final v = num.tryParse(t);
  if (v == null) return null;
  return v == v.roundToDouble() ? v.toInt() : v;
}

/// Lembretes salvos localmente no aparelho.
class AppState extends ChangeNotifier {
  AppState(this._notifier);

  static const _key = 'reminders_v2';
  final Notifier _notifier;
  final _uuid = const Uuid();

  final List<Reminder> reminders = [];
  int _nextNotifId = 1;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('data_v1'); // formato antigo (versão com veículos)
    final raw = prefs.getString(_key);
    if (raw != null) {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      reminders.addAll(
        (j['reminders'] as List).map(
          (r) => Reminder.fromJson(r as Map<String, dynamic>),
        ),
      );
      _nextNotifId = j['nextNotifId'] as int;
    }
    await _notifier.rescheduleAll(reminders);
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'reminders': reminders.map((r) => r.toJson()).toList(),
        'nextNotifId': _nextNotifId,
      }),
    );
    await _notifier.rescheduleAll(reminders);
    notifyListeners();
  }

  /// Ativos: próximos primeiro (mais perto no topo); os que já passaram
  /// vão ao fim.
  List<Reminder> get activeReminders {
    final now = DateTime.now();
    final active = reminders.where((r) => !r.isClosed);
    final upcoming = active.where((r) => !r.isPast(now)).toList()
      ..sort((a, b) => a.nextAt(now).compareTo(b.nextAt(now)));
    final past = active.where((r) => r.isPast(now)).toList()
      ..sort((a, b) => b.when.compareTo(a.when));
    return [...upcoming, ...past];
  }

  /// Encerrados, do mais recente para o mais antigo.
  List<Reminder> get closedReminders =>
      reminders.where((r) => r.isClosed).toList()
        ..sort((a, b) => b.closedAt!.compareTo(a.closedAt!));

  Future<void> close(
    Reminder r, {
    required DateTime at,
    required DateTime startedAt,
  }) => upsert(r.withClosedAt(at, startedAt: startedAt));

  Future<void> reopen(Reminder r) => upsert(r.withClosedAt(null));

  String newId() => _uuid.v4();

  int takeNotifId() => _nextNotifId++;

  Future<void> upsert(Reminder r) async {
    final i = reminders.indexWhere((x) => x.id == r.id);
    if (i >= 0) {
      reminders[i] = r;
    } else {
      reminders.add(r);
    }
    await _save();
  }

  Future<void> delete(Reminder r) async {
    reminders.removeWhere((x) => x.id == r.id);
    await _save();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
