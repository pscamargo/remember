import 'package:flutter/material.dart';

import '../shopping.dart';
import 'saved_lists_screen.dart';
import 'shopping_screen.dart';
import 'theme.dart';

/// Todas as listas em uso: Mercado, Farmácia, Viagem...
class ShoppingListsScreen extends StatelessWidget {
  const ShoppingListsScreen({super.key});

  Future<void> _create(BuildContext context) async {
    final state = ShoppingScope.of(context);
    final navigator = Navigator.of(context);
    final title = await listTitleDialog(context);
    if (title == null) return;
    final list = await state.createList(title);
    navigator.push(
      MaterialPageRoute(builder: (_) => ShoppingScreen(listId: list.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ShoppingScope.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Listas'),
        actions: [
          IconButton(
            tooltip: 'Listas guardadas',
            icon: Badge.count(
              count: state.saved.length,
              isLabelVisible: state.saved.isNotEmpty,
              child: const Icon(Icons.bookmarks_outlined),
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SavedListsScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nova lista'),
        onPressed: () => _create(context),
      ),
      body: state.lists.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const IconBadge(
                      Icons.checklist_rounded,
                      color: AppColors.onBackground,
                      size: 96,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Nenhuma lista',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppColors.onBackground,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Crie uma lista para o mercado, a farmácia, uma viagem '
                      'ou o que precisar.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.onBackgroundMuted),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
              children: [for (final l in state.lists) _ListCard(l)],
            ),
    );
  }
}

class _ListCard extends StatelessWidget {
  const _ListCard(this.list);
  final ShoppingList list;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = list.items.length;
    final bought = list.boughtCount;
    final pending = list.sortedItems.where((i) => !i.bought);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ShoppingScreen(listId: list.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      list.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (total > 0 && bought == total)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.teal,
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                total == 0
                    ? 'Lista vazia'
                    : '$bought de $total ${total == 1 ? 'item' : 'itens'}',
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
              if (total > 0) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: bought / total,
                  color: AppColors.teal,
                  backgroundColor: AppColors.teal.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
              ],
              if (pending.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  pending.map((i) => i.name).join(', '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

const _suggestions = ['Mercado', 'Farmácia', 'Casa', 'Viagem', 'Presentes'];

/// Pede o título de uma lista (nova ou renomeada). Retorna null se cancelou.
Future<String?> listTitleDialog(BuildContext context, {String? initial}) {
  final ctrl = TextEditingController(text: initial ?? '');
  final renaming = initial != null;
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final text = ctrl.text.trim();
        void submit() {
          if (ctrl.text.trim().isNotEmpty) {
            Navigator.pop(ctx, ctrl.text.trim());
          }
        }

        return AlertDialog(
          icon: Icon(
            renaming ? Icons.edit_outlined : Icons.playlist_add_rounded,
          ),
          title: Text(renaming ? 'Renomear lista' : 'Nova lista'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => submit(),
                decoration: const InputDecoration(
                  labelText: 'Título',
                  hintText: 'Ex.: Mercado, Farmácia, Viagem',
                ),
              ),
              if (!renaming) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final s in _suggestions)
                      ChoiceChip(
                        label: Text(s),
                        labelStyle: TextStyle(
                          color: Theme.of(ctx).colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                        selected: text == s,
                        onSelected: (_) => setState(() {
                          ctrl.text = s;
                          ctrl.selection = TextSelection.collapsed(
                            offset: s.length,
                          );
                        }),
                      ),
                  ],
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: text.isEmpty ? null : submit,
              child: Text(renaming ? 'Salvar' : 'Criar'),
            ),
          ],
        );
      },
    ),
  );
}
