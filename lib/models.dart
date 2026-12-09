enum DurationUnit { days, weeks, months, years }

extension DurationUnitLabel on DurationUnit {
  String label(num n) => switch (this) {
    DurationUnit.days => n == 1 ? 'dia' : 'dias',
    DurationUnit.weeks => n == 1 ? 'semana' : 'semanas',
    DurationUnit.months => n == 1 ? 'mês' : 'meses',
    DurationUnit.years => n == 1 ? 'ano' : 'anos',
  };
}

enum RepeatUnit { minutes, hours, days }

extension RepeatUnitLabel on RepeatUnit {
  String label(num n) => switch (this) {
    RepeatUnit.minutes => n == 1 ? 'minuto' : 'minutos',
    RepeatUnit.hours => n == 1 ? 'hora' : 'horas',
    RepeatUnit.days => n == 1 ? 'dia' : 'dias',
  };

  int get minutes => switch (this) {
    RepeatUnit.minutes => 1,
    RepeatUnit.hours => 60,
    RepeatUnit.days => 1440,
  };
}

/// Repetição: "a cada [amount] [unit]", a partir da data do lembrete.
/// Ex.: remédio de 8 em 8 horas.
class RepeatEvery {
  const RepeatEvery({required this.amount, required this.unit});

  final int amount;
  final RepeatUnit unit;

  Duration get interval => Duration(minutes: amount * unit.minutes);

  /// Ex.: "a cada 8 horas"
  String get text => amount == 1
      ? 'a cada ${unit.label(1)}'
      : 'a cada $amount ${unit.label(amount)}';

  Map<String, dynamic> toJson() => {'amount': amount, 'unit': unit.name};

  factory RepeatEvery.fromJson(Map<String, dynamic> j) => RepeatEvery(
    amount: j['amount'] as int,
    unit: RepeatUnit.values.byName(j['unit'] as String),
  );
}

/// "Quanto tempo dura": começou em [start] e dura [amount] [unit].
class LastingPeriod {
  LastingPeriod({
    required this.start,
    required this.amount,
    required this.unit,
  });

  final DateTime start;
  final int amount;
  final DurationUnit unit;

  DateTime get end => addDuration(start, amount, unit);

  Map<String, dynamic> toJson() => {
    'start': start.toIso8601String(),
    'amount': amount,
    'unit': unit.name,
  };

  factory LastingPeriod.fromJson(Map<String, dynamic> j) => LastingPeriod(
    start: DateTime.parse(j['start'] as String),
    amount: j['amount'] as int,
    unit: DurationUnit.values.byName(j['unit'] as String),
  );
}

/// Soma guardada no lembrete. Ex.: km atual 58.200 + 8.000 = 66.200 km.
class SumCalc {
  SumCalc({
    this.label = '',
    required this.base,
    required this.amount,
    this.unit = '',
    this.cost,
    this.previousCost,
  });

  final String label;
  final num base;
  final num amount;
  final String unit;

  /// Valor gasto (R$) desta vez.
  final num? cost;

  /// Valor gasto da vez anterior, para comparar.
  final num? previousCost;

  num get result => base + amount;

  /// Variação em % do gasto atual em relação ao anterior.
  double? get costChangePercent {
    if (cost == null || previousCost == null || previousCost == 0) return null;
    return (cost! - previousCost!) / previousCost! * 100;
  }

  Map<String, dynamic> toJson() => {
    'label': label,
    'base': base,
    'amount': amount,
    'unit': unit,
    'cost': cost,
    'previousCost': previousCost,
  };

  factory SumCalc.fromJson(Map<String, dynamic> j) => SumCalc(
    label: (j['label'] as String?) ?? '',
    base: j['base'] as num,
    amount: j['amount'] as num,
    unit: (j['unit'] as String?) ?? '',
    cost: j['cost'] as num?,
    previousCost: j['previousCost'] as num?,
  );
}

class Reminder {
  Reminder({
    required this.id,
    required this.notifId,
    required this.title,
    this.description = '',
    required this.when,
    this.notify = true,
    this.alarm = false,
    this.lasting,
    this.sum,
    this.repeat,
    this.createdAt,
    this.closedAt,
    this.startedAt,
  });

  /// Quando foi criado (nulo em lembretes antigos).
  final DateTime? createdAt;

  /// Quando foi encerrado (nulo = ativo). Encerrado não avisa mais,
  /// mas continua guardado para consulta.
  final DateTime? closedAt;

  /// Início usado para calcular quanto durou, escolhido ao encerrar.
  final DateTime? startedAt;

  bool get isClosed => closedAt != null;

  /// Encerra (ou reabre, com [at] nulo) guardando o início de [startedAt].
  Reminder withClosedAt(DateTime? at, {DateTime? startedAt}) => Reminder(
    id: id,
    notifId: notifId,
    title: title,
    description: description,
    when: when,
    notify: notify,
    alarm: alarm,
    lasting: lasting,
    sum: sum,
    repeat: repeat,
    createdAt: createdAt,
    closedAt: at,
    startedAt: at == null ? null : startedAt,
  );

  /// Início sugerido ao encerrar: quando foi criado (ou, nos antigos,
  /// o início da duração), nunca depois de [end].
  DateTime defaultStart(DateTime end) {
    final s = dateOnly(createdAt ?? lasting?.start ?? when);
    return s.isAfter(end) ? dateOnly(end) : s;
  }

  /// Dias entre o início e o encerramento (nulo se não houver os dois).
  int? get lastedDays => startedAt == null || closedAt == null
      ? null
      : daysBetween(startedAt!, closedAt!);

  final String id;
  final int notifId;
  final String title;
  final String description;

  /// Data e hora do lembrete.
  final DateTime when;

  /// Se deve disparar uma notificação em [when].
  final bool notify;

  /// Se o aviso toca como despertador: som de alarme, em loop até
  /// ser tocado ou dispensado, mesmo com notificações no silencioso.
  final bool alarm;
  final LastingPeriod? lasting;
  final SumCalc? sum;

  /// Repetição a partir de [when] (nulo = avisa uma vez só).
  final RepeatEvery? repeat;

  /// Próximo aviso depois de [now]. Sem repetição, é sempre [when].
  DateTime nextAt(DateTime now) {
    final rep = repeat;
    if (rep == null || when.isAfter(now)) return when;
    final step = rep.interval.inMinutes;
    var n = now.difference(when).inMinutes ~/ step;
    var at = when.add(Duration(minutes: n * step));
    while (!at.isAfter(now)) {
      at = when.add(Duration(minutes: ++n * step));
    }
    return at;
  }

  /// Os próximos [count] avisos depois de [now].
  List<DateTime> nextOccurrences(DateTime now, int count) {
    final rep = repeat;
    if (rep == null) return when.isAfter(now) ? [when] : [];
    final first = nextAt(now);
    return [for (var i = 0; i < count; i++) first.add(rep.interval * i)];
  }

  /// Com repetição, nunca "passa": sempre há um próximo aviso.
  bool isPast(DateTime now) => !nextAt(now).isAfter(now);

  /// Dias de calendário até o próximo aviso (0 = hoje, negativo = já passou).
  int daysUntil(DateTime now) =>
      dateOnly(nextAt(now)).difference(dateOnly(now)).inDays;

  Map<String, dynamic> toJson() => {
    'id': id,
    'notifId': notifId,
    'title': title,
    'description': description,
    'when': when.toIso8601String(),
    'notify': notify,
    'alarm': alarm,
    'lasting': lasting?.toJson(),
    'sum': sum?.toJson(),
    'repeat': repeat?.toJson(),
    'createdAt': createdAt?.toIso8601String(),
    'closedAt': closedAt?.toIso8601String(),
    'startedAt': startedAt?.toIso8601String(),
  };

  factory Reminder.fromJson(Map<String, dynamic> j) => Reminder(
    id: j['id'] as String,
    notifId: j['notifId'] as int,
    title: j['title'] as String,
    description: (j['description'] as String?) ?? '',
    when: DateTime.parse(j['when'] as String),
    notify: (j['notify'] as bool?) ?? true,
    alarm: (j['alarm'] as bool?) ?? false,
    lasting: j['lasting'] == null
        ? null
        : LastingPeriod.fromJson(j['lasting'] as Map<String, dynamic>),
    sum: j['sum'] == null
        ? null
        : SumCalc.fromJson(j['sum'] as Map<String, dynamic>),
    repeat: j['repeat'] == null
        ? null
        : RepeatEvery.fromJson(j['repeat'] as Map<String, dynamic>),
    createdAt: _date(j['createdAt']),
    closedAt: _date(j['closedAt']),
    startedAt: _date(j['startedAt']),
  );
}

DateTime? _date(Object? s) => s == null ? null : DateTime.parse(s as String);

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Dias de calendário de [from] até [to].
int daysBetween(DateTime from, DateTime to) =>
    dateOnly(to).difference(dateOnly(from)).inDays;

/// Ex.: "1 dia", "10 dias", "menos de 1 dia".
String daysText(int d) =>
    d <= 0 ? 'menos de 1 dia' : (d == 1 ? '1 dia' : '$d dias');

/// Soma a duração mantendo o horário e o dia do mês quando possível
/// (31/01 + 1 mês = 28 ou 29/02).
DateTime addDuration(DateTime from, int amount, DurationUnit unit) {
  DateTime at(int y, int m, int d) => DateTime(y, m, d, from.hour, from.minute);
  switch (unit) {
    case DurationUnit.days:
      return at(from.year, from.month, from.day + amount);
    case DurationUnit.weeks:
      return at(from.year, from.month, from.day + amount * 7);
    case DurationUnit.months:
    case DurationUnit.years:
      final months = unit == DurationUnit.years ? amount * 12 : amount;
      final y = from.year + (from.month - 1 + months) ~/ 12;
      final m = (from.month - 1 + months) % 12 + 1;
      final lastDay = DateTime(y, m + 1, 0).day;
      return at(y, m, from.day > lastDay ? lastDay : from.day);
  }
}
