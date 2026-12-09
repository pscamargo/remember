import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../app_state.dart';
import '../models.dart';
import 'dialogs.dart';
import 'theme.dart';

final _intOnly = [FilteringTextInputFormatter.digitsOnly];
final _numberChars = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];

class ReminderFormScreen extends StatefulWidget {
  const ReminderFormScreen({super.key, this.existing});
  final Reminder? existing;

  @override
  State<ReminderFormScreen> createState() => _ReminderFormScreenState();
}

class _ReminderFormScreenState extends State<ReminderFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();

  late DateTime _date;
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);
  bool _notify = true;
  bool _alarm = false;

  // Repetir
  bool _useRepeat = false;
  final _repeatAmount = TextEditingController();
  RepeatUnit _repeatUnit = RepeatUnit.hours;

  // Soma
  bool _useSum = false;
  final _sumLabel = TextEditingController();
  final _sumBase = TextEditingController();
  final _sumAmount = TextEditingController();
  final _sumUnit = TextEditingController();
  final _sumCost = TextEditingController();

  @override
  void initState() {
    super.initState();
    final r = widget.existing;
    if (r == null) {
      _date = dateOnly(DateTime.now()).add(const Duration(days: 1));
      return;
    }
    _title.text = r.title;
    _description.text = r.description;
    _date = dateOnly(r.when);
    _time = TimeOfDay.fromDateTime(r.when);
    _notify = r.notify;
    _alarm = r.alarm;
    final rep = r.repeat;
    if (rep != null) {
      _useRepeat = true;
      _repeatAmount.text = '${rep.amount}';
      _repeatUnit = rep.unit;
    }
    final s = r.sum;
    if (s != null) {
      _useSum = true;
      _sumLabel.text = s.label;
      _sumBase.text = fmtNum(s.base);
      _sumAmount.text = fmtNum(s.amount);
      _sumUnit.text = s.unit;
      if (s.cost != null) {
        _sumCost.text = NumberFormat.decimalPatternDigits(
          locale: 'pt_BR',
          decimalDigits: 2,
        ).format(s.cost);
      }
    }
  }

  RepeatEvery? get _repeat {
    final n = int.tryParse(_repeatAmount.text);
    if (!_useRepeat || n == null || n <= 0) return null;
    return RepeatEvery(amount: n, unit: _repeatUnit);
  }

  /// "Daqui a X horas": define data e hora a partir de agora.
  Future<void> _pickFromNow() async {
    final hours = await showDialog<int>(
      context: context,
      builder: (_) => const _FromNowDialog(),
    );
    if (hours == null) return;
    final at = DateTime.now().add(Duration(hours: hours));
    setState(() {
      _date = dateOnly(at);
      _time = TimeOfDay.fromDateTime(at);
    });
  }

  SumCalc? get _sum {
    final base = parseNum(_sumBase.text);
    final amount = parseNum(_sumAmount.text);
    if (!_useSum || base == null || amount == null) return null;
    final cost = parseNum(_sumCost.text);
    final old = widget.existing?.sum;
    // Mudou o valor gasto? O que estava salvo vira o "anterior".
    final previous = (old?.cost != null && cost != null && cost != old!.cost)
        ? old.cost
        : old?.previousCost;
    return SumCalc(
      label: _sumLabel.text.trim(),
      base: base,
      amount: amount,
      unit: _sumUnit.text.trim(),
      cost: cost,
      previousCost: cost == null ? null : previous,
    );
  }

  /// Valor gasto salvo antes desta edição.
  num? get _oldCost => widget.existing?.sum?.cost;

  /// Data e hora escolhidas.
  DateTime get _when {
    final day = _date;
    return DateTime(day.year, day.month, day.day, _time.hour, _time.minute);
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _time);
    if (t != null) setState(() => _time = t);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final state = AppScope.of(context);
    final old = widget.existing;
    final r = Reminder(
      id: old?.id ?? state.newId(),
      notifId: old?.notifId ?? state.takeNotifId(),
      title: _title.text.trim(),
      description: _description.text.trim(),
      when: _when,
      notify: _notify,
      alarm: _alarm,
      lasting: old?.lasting,
      createdAt: old?.createdAt ?? DateTime.now(),
      sum: _sum,
      repeat: _repeat,
      closedAt: old?.closedAt,
      startedAt: old?.startedAt,
    );
    final nav = Navigator.of(context);
    await state.upsert(r);
    nav.pop();
  }

  Future<void> _delete() async {
    final nav = Navigator.of(context);
    if (await confirmDeleteReminder(context, widget.existing!)) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isNew = widget.existing == null;
    final when = _when;
    final now = DateTime.now();
    final repeat = _repeat;
    // Com repetição, o que importa é o próximo aviso.
    final next = repeat == null
        ? when
        : Reminder(
            id: '',
            notifId: 0,
            title: '',
            when: when,
            repeat: repeat,
          ).nextAt(now);
    final rebuild = (String _) => setState(() {});

    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? 'Novo lembrete' : 'Lembrete'),
        actions: [
          if (!isNew)
            widget.existing!.isClosed
                ? IconButton(
                    tooltip: 'Reabrir lembrete',
                    icon: const Icon(Icons.unarchive_outlined),
                    onPressed: () async {
                      final nav = Navigator.of(context);
                      await reopenReminder(context, widget.existing!);
                      nav.pop();
                    },
                  )
                : IconButton(
                    tooltip: 'Encerrar lembrete',
                    icon: const Icon(Icons.task_alt),
                    onPressed: () async {
                      final nav = Navigator.of(context);
                      if (await closeReminder(context, widget.existing!)) {
                        nav.pop();
                      }
                    },
                  ),
          if (!isNew)
            IconButton(
              tooltip: 'Excluir lembrete',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: GradientButton(
            icon: Icons.check_rounded,
            label: isNew ? 'Criar lembrete' : 'Salvar',
            gradient: AppColors.warmGradient,
            onPressed: _save,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                child: Column(
                  children: [
                    TextFormField(
                      controller: _title,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Título',
                        hintText: 'Ex.: Comprar leite',
                      ),
                      validator: (s) => (s == null || s.trim().isEmpty)
                          ? 'Informe um título'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _description,
                      minLines: 2,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Descrição (opcional)',
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ---- Data e hora ----
            Card(
              margin: const EdgeInsets.symmetric(vertical: 6),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const IconBadge(
                          Icons.event_rounded,
                          color: AppColors.violet,
                          size: 32,
                        ),
                        const SizedBox(width: 10),
                        Text('Data e hora', style: theme.textTheme.titleMedium),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _PickButton(
                            icon: Icons.calendar_month_rounded,
                            label: dateFormat.format(when),
                            onTap: _pickDate,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _PickButton(
                            icon: Icons.schedule_rounded,
                            label: _time.format(context),
                            onTap: _pickTime,
                          ),
                        ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        icon: const Icon(Icons.more_time_rounded),
                        label: const Text('Daqui a … horas'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.coral,
                        ),
                        onPressed: _pickFromNow,
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: IconBadge(
                        _notify
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_off_outlined,
                        color: _notify
                            ? AppColors.violet
                            : theme.colorScheme.outline,
                      ),
                      title: const Text('Me avisar'),
                      subtitle: Text(
                        !_notify
                            ? 'Sem notificação'
                            : repeat == null
                            ? 'Notificação em ${fmtWhen(when)}'
                            : 'Próxima em ${fmtWhen(next)}, depois ${repeat.text}',
                      ),
                      value: _notify,
                      onChanged: (v) => setState(() => _notify = v),
                    ),
                    if (_notify)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: IconBadge(
                          _alarm
                              ? Icons.alarm_on_rounded
                              : Icons.alarm_off_rounded,
                          color: _alarm
                              ? AppColors.coral
                              : theme.colorScheme.outline,
                        ),
                        title: const Text('Tocar como alarme'),
                        subtitle: Text(
                          _alarm
                              ? 'Som de despertador até você tocar no aviso'
                              : 'Som normal de notificação',
                        ),
                        value: _alarm,
                        activeTrackColor: AppColors.coral,
                        onChanged: (v) => setState(() => _alarm = v),
                      ),
                  ],
                ),
              ),
            ),

            // ---- Repetir ----
            _Section(
              icon: Icons.repeat_rounded,
              color: AppColors.purple,
              title: 'Repetir',
              subtitle: 'Ex.: remédio de 8 em 8 horas',
              value: _useRepeat,
              onChanged: (v) => setState(() {
                _useRepeat = v;
                if (v && _repeatAmount.text.isEmpty) _repeatAmount.text = '8';
              }),
              children: [
                Row(
                  children: [
                    const Text('A cada'),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 80,
                      child: TextFormField(
                        controller: _repeatAmount,
                        keyboardType: TextInputType.number,
                        inputFormatters: _intOnly,
                        decoration: const InputDecoration(labelText: 'Tempo'),
                        onChanged: rebuild,
                        validator: (s) =>
                            _useRepeat && (int.tryParse(s ?? '') ?? 0) <= 0
                            ? 'Informe'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<RepeatUnit>(
                        initialValue: _repeatUnit,
                        decoration: const InputDecoration(labelText: ' '),
                        items: [
                          for (final u in RepeatUnit.values)
                            DropdownMenuItem(value: u, child: Text(u.label(2))),
                        ],
                        onChanged: (u) => setState(() => _repeatUnit = u!),
                      ),
                    ),
                  ],
                ),
                if (repeat != null)
                  _Hint(
                    'Avisa em ${fmtWhen(next)} e depois ${repeat.text}, '
                    'até você encerrar o lembrete.',
                  ),
              ],
            ),

            // ---- Soma ----
            _Section(
              icon: Icons.calculate_rounded,
              color: AppColors.teal,
              title: 'Soma',
              subtitle: 'Ex.: km atual + km que o óleo roda',
              value: _useSum,
              onChanged: (v) => setState(() => _useSum = v),
              children: [
                TextFormField(
                  controller: _sumLabel,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'O que é (opcional)',
                    hintText: 'Ex.: Próxima troca de óleo',
                  ),
                  onChanged: rebuild,
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _sumBase,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: _numberChars,
                        decoration: const InputDecoration(
                          labelText: 'Valor atual',
                          hintText: '58.200',
                        ),
                        onChanged: rebuild,
                        validator: (s) => _useSum && parseNum(s ?? '') == null
                            ? 'Informe'
                            : null,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text('+', style: TextStyle(fontSize: 22)),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: _sumAmount,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: _numberChars,
                        decoration: const InputDecoration(
                          labelText: 'Quanto soma',
                          hintText: '8.000',
                        ),
                        onChanged: rebuild,
                        validator: (s) => _useSum && parseNum(s ?? '') == null
                            ? 'Informe'
                            : null,
                      ),
                    ),
                  ],
                ),
                TextFormField(
                  controller: _sumUnit,
                  decoration: const InputDecoration(
                    labelText: 'Unidade (opcional)',
                    hintText: 'Ex.: km',
                  ),
                  onChanged: rebuild,
                ),
                if (_sum != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      '= ${fmtNum(_sum!.result)}${_sum!.unit.isEmpty ? '' : ' ${_sum!.unit}'}',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _sumCost,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: _numberChars,
                  decoration: const InputDecoration(
                    labelText: 'Valor gasto (opcional)',
                    hintText: 'Ex.: 250,00',
                    prefixText: r'R$ ',
                  ),
                  onChanged: rebuild,
                ),
                if (_sum?.cost != null && _sum?.previousCost != null)
                  _Hint(
                    'Comparando: ${describeCost(_sum!)}',
                    color: _sum!.cost! > _sum!.previousCost!
                        ? theme.colorScheme.error
                        : Colors.green.shade700,
                  )
                else if (_oldCost != null)
                  _Hint(
                    'Gasto anterior: ${fmtMoney(_oldCost!)}. '
                    'Ao mudar o valor, o app guarda o anterior para comparar.',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Botão de escolher data ou hora: valor em destaque sobre fundo suave.
class _PickButton extends StatelessWidget {
  const _PickButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.primary.withValues(alpha: 0.09),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: cs.primary, size: 22),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: cs.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    required this.children,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(vertical: 6),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(
        color: value
            ? color.withValues(alpha: 0.6)
            : Theme.of(context).colorScheme.outlineVariant
                  .withValues(alpha: 0.5),
        width: value ? 2 : 1,
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: const EdgeInsets.only(left: 12),
            secondary: IconBadge(icon, color: color),
            title: Text(title),
            subtitle: Text(subtitle),
            value: value,
            activeTrackColor: color,
            onChanged: onChanged,
          ),
          if (value)
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
            ),
        ],
      ),
    ),
  );
}

/// Pergunta "daqui a quantas horas?" e devolve o número de horas.
class _FromNowDialog extends StatefulWidget {
  const _FromNowDialog();

  @override
  State<_FromNowDialog> createState() => _FromNowDialogState();
}

class _FromNowDialogState extends State<_FromNowDialog> {
  final _hours = TextEditingController();

  @override
  void dispose() {
    _hours.dispose();
    super.dispose();
  }

  void _done(int? h) {
    if (h != null && h > 0) Navigator.pop(context, h);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Daqui a quantas horas?'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final h in const [1, 2, 4, 6, 8, 12])
              ActionChip(label: Text('$h h'), onPressed: () => _done(h)),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _hours,
          autofocus: false,
          keyboardType: TextInputType.number,
          inputFormatters: _intOnly,
          decoration: const InputDecoration(
            labelText: 'Outro',
            suffixText: 'horas',
          ),
          onSubmitted: (s) => _done(int.tryParse(s)),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () => _done(int.tryParse(_hours.text)),
        child: const Text('OK'),
      ),
    ],
  );
}

class _Hint extends StatelessWidget {
  const _Hint(this.text, {this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 16, color: c),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text, style: TextStyle(color: c)),
          ),
        ],
      ),
    );
  }
}
