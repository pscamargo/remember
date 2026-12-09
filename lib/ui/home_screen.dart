import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import 'dialogs.dart';
import 'reminder_form.dart';
import 'theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final active = state.activeReminders;
    final closed = state.closedReminders;

    return Scaffold(
      appBar: AppBar(title: const Text('Lembretes')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add_rounded, size: 28),
        label: const Text('Novo lembrete'),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ReminderFormScreen()),
        ),
      ),
      body: active.isEmpty && closed.isEmpty
          ? const _EmptyState()
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
              children: [
                if (active.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text(
                        'Nenhum lembrete ativo.',
                        style: TextStyle(
                          color: AppColors.onBackground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                for (final r in active) _ReminderCard(r),
                if (closed.isNotEmpty)
                  Theme(
                    // remove as linhas da ExpansionTile
                    data: Theme.of(context)
                        .copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(horizontal: 4),
                      textColor: AppColors.onBackground,
                      collapsedTextColor: AppColors.onBackground,
                      iconColor: AppColors.onBackground,
                      collapsedIconColor: AppColors.onBackground,
                      leading: const Icon(Icons.inventory_2_outlined),
                      title: Text('Encerrados (${closed.length})'),
                      children: [for (final r in closed) _ReminderCard(r)],
                    ),
                  ),
              ],
            ),
    );
  }
}

/// Texto e cor de "quando": Hoje / Amanhã / em N dias.
/// Nulo quando a data já chegou: o lembrete segue ativo, sem etiqueta.
(String, Color)? relativeWhen(Reminder r, DateTime now, ColorScheme cs) {
  if (r.isPast(now)) return null;
  final d = r.daysUntil(now);
  if (d == 0) return ('Hoje', AppColors.coral);
  if (d == 1) return ('Amanhã', AppColors.orange);
  return ('em $d dias', cs.primary);
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard(this.r);
  final Reminder r;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final now = DateTime.now();
    final badge = r.isClosed
        ? ('Encerrado', cs.outline)
        : relativeWhen(r, now, cs);
    final muted = TextStyle(color: cs.onSurfaceVariant);
    // Cor de destaque do cartão: urgência, alarme ou neutra.
    final accent = r.isClosed
        ? cs.outline
        : badge?.$2 ?? (r.alarm ? AppColors.coral : cs.primary);

    return Opacity(
      opacity: r.isClosed ? 0.6 : 1,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.14),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ReminderFormScreen(existing: r),
              ),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 6, color: accent),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  r.title,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                              if (badge != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badge.$2,
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: badge.$2.withValues(alpha: 0.35),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    badge.$1,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 4),
                            ],
                          ),
                          if (r.description.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4, right: 12),
                              child: Text(
                                r.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: muted,
                              ),
                            ),
                          const SizedBox(height: 10),
                          _Line(
                            color: r.alarm && r.notify
                                ? AppColors.coral
                                : cs.primary,
                            !r.notify
                                ? Icons.notifications_off_outlined
                                : r.alarm
                                ? Icons.alarm_on_outlined
                                : Icons.notifications_active_outlined,
                            (r.repeat != null && !r.isClosed
                                    ? 'Próximo: ${fmtWhen(r.nextAt(now))}'
                                    : fmtWhen(r.when)) +
                                (!r.notify
                                    ? ' · sem aviso'
                                    : r.alarm
                                    ? ' · alarme'
                                    : ''),
                          ),
                          if (r.repeat != null)
                            _Line(
                              Icons.repeat,
                              'Repete ${r.repeat!.text}',
                              color: AppColors.purple,
                            ),
                          if (r.sum != null)
                            _Line(
                              Icons.calculate_outlined,
                              describeSum(r.sum!),
                              color: AppColors.teal,
                            ),
                          if (r.sum?.cost != null)
                            _Line(
                              Icons.payments_outlined,
                              'Gasto: ${describeCost(r.sum!)}',
                              color: AppColors.orange,
                            ),
                          if (r.isClosed && r.lastedDays != null)
                            _Line(
                              Icons.hourglass_bottom,
                              'Durou ${daysText(r.lastedDays!)} · ${dateFormat.format(r.startedAt!)} a ${dateFormat.format(r.closedAt!)}',
                            )
                          else if (r.isClosed)
                            _Line(
                              Icons.inventory_2_outlined,
                              'Encerrado em ${dateFormat.format(r.closedAt!)}',
                            ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              if (r.isClosed)
                                FilledButton.tonalIcon(
                                  icon: const Icon(
                                    Icons.unarchive_outlined,
                                    size: 20,
                                  ),
                                  label: const Text('Reabrir'),
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 40),
                                  ),
                                  onPressed: () => reopenReminder(context, r),
                                )
                              else
                                FilledButton.icon(
                                  icon: const Icon(
                                    Icons.check_rounded,
                                    size: 20,
                                  ),
                                  label: const Text('Encerrar'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.teal,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(0, 40),
                                  ),
                                  onPressed: () => closeReminder(context, r),
                                ),
                              const Spacer(),
                              IconButton.filledTonal(
                                tooltip: 'Excluir lembrete',
                                icon: const Icon(Icons.delete_outline_rounded),
                                style: IconButton.styleFrom(
                                  backgroundColor: cs.error.withValues(
                                    alpha: 0.1,
                                  ),
                                  foregroundColor: cs.error,
                                ),
                                onPressed: () =>
                                    confirmDeleteReminder(context, r),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.text, {this.color});
  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 3, bottom: 3, right: 8),
    child: Row(
      children: [
        IconBadge(
          icon,
          color: color ?? Theme.of(context).colorScheme.primary,
          size: 28,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    ),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const IconBadge(
              Icons.notifications_none_rounded,
              color: AppColors.onBackground,
              size: 96,
            ),
            const SizedBox(height: 16),
            Text(
              'Nenhum lembrete ainda',
              style: theme.textTheme.titleMedium?.copyWith(
                color: AppColors.onBackground,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Toque em "Novo lembrete" para criar o primeiro.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.onBackgroundMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
