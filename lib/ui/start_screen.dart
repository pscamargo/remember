import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../app_state.dart';
import '../shopping.dart';
import 'home_screen.dart';
import 'update_banner.dart';
import 'shopping_lists_screen.dart';
import 'theme.dart';

/// Tela inicial: escolhe entre Lembretes e Listas.
class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reminders = AppScope.of(context);
    final shopping = ShoppingScope.of(context);
    final now = DateTime.now();

    // Resumo dos lembretes
    final active = reminders.activeReminders;
    final next = active.where((r) => !r.isPast(now)).firstOrNull;
    final reminderSummary = [
      active.isEmpty
          ? 'Nenhum lembrete ativo'
          : '${active.length} ${active.length == 1 ? 'ativo' : 'ativos'}',
      if (next != null)
        'Próximo: ${next.title}, ${_relative(next.nextAt(now), now)}',
    ];

    // Resumo das listas
    final lists = shopping.lists;
    final pending = shopping.pendingCount;
    final shoppingSummary = [
      lists.isEmpty
          ? 'Nenhuma lista'
          : lists.length <= 3
          ? lists.map((l) => l.title).join(' · ')
          : '${lists.length} listas',
      if (lists.isNotEmpty)
        pending == 0
            ? 'Nada pendente'
            : '$pending ${pending == 1 ? 'item pendente' : 'itens pendentes'}',
      if (shopping.saved.isNotEmpty)
        '${shopping.saved.length} ${shopping.saved.length == 1 ? 'lista guardada' : 'listas guardadas'}',
    ];

    final today = DateFormat("EEEE, d 'de' MMMM", 'pt_BR').format(now);

    final hour = now.hour;
    final greeting = hour < 12
        ? 'Bom dia'
        : hour < 18
        ? 'Boa tarde'
        : 'Boa noite';

    // Ícones claros na barra de status, sobre o cabeçalho roxo.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        bottomNavigationBar: const _VersionFooter(),
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            // ---- Cabeçalho ----
            Container(
              decoration: const BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(36),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Stack(
                  children: [
                    Positioned(
                      right: -30,
                      top: -10,
                      child: Icon(
                        Icons.notifications_rounded,
                        size: 180,
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              today[0].toUpperCase() + today.substring(1),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            '$greeting!',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'O que vamos lembrar hoje?',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const UpdateBanner(),

            // ---- Atalhos ----
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              child: Column(
                children: [
                  _MenuCard(
                    icon: Icons.notifications_active_rounded,
                    title: 'Lembretes',
                    lines: reminderSummary,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.orange, AppColors.coral],
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const HomeScreen()),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _MenuCard(
                    icon: Icons.checklist_rounded,
                    title: 'Listas',
                    lines: shoppingSummary,
                    gradient: AppColors.freshGradient,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ShoppingListsScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _relative(DateTime when, DateTime now) {
  final d = DateUtils.dateOnly(when).difference(DateUtils.dateOnly(now)).inDays;
  if (d == 0) return 'hoje às ${timeFormat.format(when)}';
  if (d == 1) return 'amanhã';
  return 'em $d dias';
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.icon,
    required this.title,
    required this.lines,
    required this.gradient,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final List<String> lines;
  final LinearGradient gradient;
  final VoidCallback onTap;

  static const onColor = Colors.white;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: gradient.colors.first.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(icon, size: 34, color: onColor),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: onColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      for (final l in lines)
                        Text(
                          l,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: onColor.withValues(alpha: 0.92),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 20,
                    color: gradient.colors.last,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rodapé: "Ciranda Virtual: Remember v2.0.x", com a versão instalada.
class _VersionFooter extends StatelessWidget {
  const _VersionFooter();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: FutureBuilder<PackageInfo>(
          future: PackageInfo.fromPlatform(),
          builder: (context, snap) {
            final version = snap.data?.version;
            return Text(
              'Ciranda Virtual: Remember${version == null ? '' : ' v$version'}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.onBackgroundMuted,
                fontWeight: FontWeight.w600,
              ),
            );
          },
        ),
      ),
    );
  }
}
