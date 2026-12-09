import 'package:flutter/material.dart';

import '../app_state.dart' show dateFormat;
import '../shopping.dart';
import 'shopping_screen.dart';
import 'theme.dart';

class SavedListsScreen extends StatelessWidget {
  const SavedListsScreen({super.key});

  Future<void> _use(BuildContext context, SavedList list) async {
    final state = ShoppingScope.of(context);
    final navigator = Navigator.of(context);
    final created = await state.useSaved(list);
    navigator.pushReplacement(
      MaterialPageRoute(builder: (_) => ShoppingScreen(listId: created.id)),
    );
  }

  Future<void> _delete(BuildContext context, SavedList list) async {
    final state = ShoppingScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final at = state.saved.indexOf(list);
    await state.deleteSaved(list);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Lista "${list.name}" apagada'),
        action: SnackBarAction(
          label: 'Desfazer',
          onPressed: () => state.restoreSaved(list, at),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ShoppingScope.of(context);
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);

    return Scaffold(
      appBar: AppBar(title: const Text('Listas guardadas')),
      body: state.saved.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const IconBadge(
                      Icons.bookmarks_rounded,
                      color: AppColors.onBackground,
                      size: 96,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Nenhuma lista guardada',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppColors.onBackground,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Dentro de uma lista, use o menu ⋮ → "Guardar lista" '
                      'para criar outra igual depois.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.onBackgroundMuted),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                for (final list in state.saved)
                  Card(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _use(context, list),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 4, 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              list.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${list.items.length} itens · guardada em '
                              '${dateFormat.format(list.savedAt)}',
                              style: muted,
                            ),
                            const SizedBox(height: 6),
                            Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: Text(
                                list.items.map((i) => i.name).join(', '),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Row(
                              children: [
                                TextButton.icon(
                                  icon: const Icon(Icons.playlist_add_check),
                                  label: const Text(
                                    'Criar lista a partir desta',
                                  ),
                                  onPressed: () => _use(context, list),
                                ),
                                const Spacer(),
                                IconButton(
                                  tooltip: 'Apagar lista guardada',
                                  icon: const Icon(Icons.delete_outline),
                                  color: theme.colorScheme.error,
                                  onPressed: () => _delete(context, list),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
