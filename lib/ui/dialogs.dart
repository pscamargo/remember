import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';

/// Pergunta a data de encerramento (e o início), mostra quanto durou e
/// encerra o lembrete (não avisa mais, mas fica guardado), com "Desfazer".
/// Retorna true se encerrou.
Future<bool> closeReminder(BuildContext context, Reminder r) async {
  final state = AppScope.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final dates = await showDialog<(DateTime, DateTime)>(
    context: context,
    builder: (_) => _CloseDialog(r),
  );
  if (dates == null) return false;
  final (start, end) = dates;
  await state.close(r, at: end, startedAt: start);
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        '"${r.title}" encerrado · durou ${daysText(daysBetween(start, end))}',
      ),
      action: SnackBarAction(
        label: 'Desfazer',
        onPressed: () => state.reopen(r),
      ),
    ),
  );
  return true;
}

class _CloseDialog extends StatefulWidget {
  const _CloseDialog(this.r);
  final Reminder r;

  @override
  State<_CloseDialog> createState() => _CloseDialogState();
}

class _CloseDialogState extends State<_CloseDialog> {
  DateTime _end = dateOnly(DateTime.now());

  /// Início = dia em que o lembrete foi criado.
  DateTime get _start => widget.r.defaultStart(_end);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = daysBetween(_start, _end);
    return AlertDialog(
      icon: const Icon(Icons.task_alt),
      title: const Text('Encerrar lembrete'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('"${widget.r.title}"', textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Text('Terminou em', style: theme.textTheme.labelLarge),
          const SizedBox(height: 4),
          OutlinedButton.icon(
            icon: const Icon(Icons.event_busy),
            label: Text(dateFormat.format(_end)),
            onPressed: () async {
              // não pode terminar antes de ser criado
              final created = widget.r.defaultStart(DateTime(2100));
              final d = await showDatePicker(
                context: context,
                initialDate: _end,
                firstDate: created.isAfter(_end) ? _end : created,
                lastDate: DateTime(2100),
                helpText: 'Terminou em',
              );
              if (d != null) setState(() => _end = d);
            },
          ),
          const SizedBox(height: 20),
          Text(
            'Durou ${daysText(days)}',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Criado em ${dateFormat.format(_start)}',
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            // Hoje: guarda a hora atual; outro dia: só a data.
            final now = DateTime.now();
            final end = dateOnly(now) == _end ? now : _end;
            Navigator.pop(context, (_start, end));
          },
          child: const Text('Encerrar'),
        ),
      ],
    );
  }
}

/// Volta um lembrete encerrado para a lista ativa.
Future<void> reopenReminder(BuildContext context, Reminder r) async {
  final state = AppScope.of(context);
  final messenger = ScaffoldMessenger.of(context);
  await state.reopen(r);
  messenger.showSnackBar(SnackBar(content: Text('"${r.title}" reaberto')));
}

/// Pede confirmação e exclui o lembrete, oferecendo "Desfazer".
/// Retorna true se excluiu.
Future<bool> confirmDeleteReminder(BuildContext context, Reminder r) async {
  final state = AppScope.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.delete_outline),
      title: const Text('Excluir lembrete?'),
      content: Text('"${r.title}" será removido.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(ctx).colorScheme.error,
            foregroundColor: Theme.of(ctx).colorScheme.onError,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Excluir'),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  await state.delete(r);
  messenger.showSnackBar(
    SnackBar(
      content: Text('"${r.title}" excluído'),
      action: SnackBarAction(
        label: 'Desfazer',
        onPressed: () => state.upsert(r),
      ),
    ),
  );
  return true;
}
