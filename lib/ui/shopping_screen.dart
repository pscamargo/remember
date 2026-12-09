import 'package:flutter/material.dart';

import '../shopping.dart';
import 'shopping_lists_screen.dart';
import 'theme.dart';

class ShoppingScreen extends StatefulWidget {
  const ShoppingScreen({super.key, required this.listId});

  final String listId;

  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

enum _MenuAction { rename, save, uncheckAll, removeBought, delete }

class _ShoppingScreenState extends State<ShoppingScreen> {
  final _name = TextEditingController();
  final _qty = TextEditingController();
  final _nameFocus = FocusNode();

  @override
  void dispose() {
    _name.dispose();
    _qty.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (_name.text.trim().isEmpty) {
      _nameFocus.requestFocus();
      return;
    }
    final state = ShoppingScope.of(context);
    final list = state.byId(widget.listId);
    if (list == null) return;
    await state.add(list, _name.text, _qty.text);
    _name.clear();
    _qty.clear();
    _nameFocus.requestFocus();
  }

  Future<void> _rename(ShoppingList list) async {
    final title = await listTitleDialog(context, initial: list.title);
    if (title != null && mounted) {
      await ShoppingScope.of(context).renameList(list, title);
    }
  }

  Future<void> _onMenu(ShoppingList list, _MenuAction a) async {
    final state = ShoppingScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    switch (a) {
      case _MenuAction.rename:
        await _rename(list);
      case _MenuAction.save:
        await saveListDialog(context, list);
      case _MenuAction.delete:
        final navigator = Navigator.of(context);
        final at = await state.deleteList(list);
        navigator.pop();
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Text('Lista "${list.title}" apagada'),
            action: SnackBarAction(
              label: 'Desfazer',
              onPressed: () => state.restoreList(list, at),
            ),
          ),
        );
      case _MenuAction.uncheckAll:
        await state.uncheckAll(list);
      case _MenuAction.removeBought:
        final removed = await state.removeBought(list);
        messenger.showSnackBar(
          SnackBar(
            content: Text('${removed.length} marcado(s) removido(s)'),
            action: SnackBarAction(
              label: 'Desfazer',
              onPressed: () async {
                for (final i in removed) {
                  await state.put(list, i);
                }
              },
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ShoppingScope.of(context);
    final theme = Theme.of(context);
    final list = state.byId(widget.listId);
    // A lista foi apagada (a tela está saindo).
    if (list == null) return Scaffold(appBar: AppBar());
    final items = list.sortedItems;
    final total = list.items.length;
    final bought = list.boughtCount;

    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onTap: () => _rename(list),
          child: Text(list.title, overflow: TextOverflow.ellipsis),
        ),
        actions: [
          PopupMenuButton<_MenuAction>(
            onSelected: (a) => _onMenu(list, a),
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: _MenuAction.rename,
                child: ListTile(
                  leading: Icon(Icons.edit_outlined),
                  title: Text('Renomear'),
                ),
              ),
              PopupMenuItem(
                value: _MenuAction.save,
                enabled: total > 0,
                child: const ListTile(
                  leading: Icon(Icons.bookmark_add_outlined),
                  title: Text('Guardar lista'),
                ),
              ),
              PopupMenuItem(
                value: _MenuAction.uncheckAll,
                enabled: bought > 0,
                child: const ListTile(
                  leading: Icon(Icons.remove_done),
                  title: Text('Desmarcar todos'),
                ),
              ),
              PopupMenuItem(
                value: _MenuAction.removeBought,
                enabled: bought > 0,
                child: const ListTile(
                  leading: Icon(Icons.playlist_remove),
                  title: Text('Remover marcados'),
                ),
              ),
              const PopupMenuItem(
                value: _MenuAction.delete,
                child: ListTile(
                  leading: Icon(Icons.delete_outline),
                  title: Text('Apagar lista'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (total > 0)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              decoration: BoxDecoration(
                gradient: AppColors.freshGradient,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.teal.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$bought',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5, left: 6),
                        child: Text(
                          'de $total marcados',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (bought == total)
                        const Icon(
                          Icons.celebration_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: bought / total,
                    color: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Toque para marcar · segure para editar',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: total == 0
                ? const _EmptyList()
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 8),
                    itemCount: items.length,
                    itemBuilder: (_, i) => _ItemTile(list, items[i]),
                  ),
          ),
          _AddBar(name: _name, qty: _qty, nameFocus: _nameFocus, onAdd: _add),
        ],
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile(this.list, this.item);
  final ShoppingList list;
  final ShoppingItem item;

  Future<void> _delete(BuildContext context) async {
    final state = ShoppingScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final at = await state.remove(list, item);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('"${item.name}" removido'),
        action: SnackBarAction(
          label: 'Desfazer',
          onPressed: () => state.put(list, item, at: at),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ShoppingScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final done = item.bought;
    final style = TextStyle(
      decoration: done ? TextDecoration.lineThrough : null,
      color: done ? cs.outline : null,
    );

    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: cs.error,
          borderRadius: BorderRadius.circular(18),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) => _delete(context),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        color: done
            ? AppColors.teal.withValues(alpha: 0.08)
            : cs.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ListTile(
          contentPadding: const EdgeInsets.only(left: 8, right: 4),
          leading: Transform.scale(
            scale: 1.2,
            child: Checkbox(
              value: done,
              onChanged: (_) => state.toggle(list, item),
            ),
          ),
          title: Text(
            item.name,
            style: style.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          subtitle: item.quantity.isEmpty
              ? null
              : Text('Qtd: ${item.quantity}', style: style),
          trailing: IconButton(
            tooltip: 'Remover da lista',
            icon: const Icon(Icons.close_rounded),
            color: cs.outline,
            onPressed: () => _delete(context),
          ),
          onTap: () => state.toggle(list, item),
          onLongPress: () => _editItemDialog(context, list, item),
        ),
      ),
    );
  }
}

Future<void> _editItemDialog(
  BuildContext context,
  ShoppingList list,
  ShoppingItem item,
) async {
  final state = ShoppingScope.of(context);
  final name = TextEditingController(text: item.name);
  final qty = TextEditingController(text: item.quantity);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Editar item'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: name,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Item'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: qty,
            decoration: const InputDecoration(
              labelText: 'Quantidade',
              hintText: 'Ex.: 2, 1 kg, 3 caixas',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Salvar'),
        ),
      ],
    ),
  );
  if (ok == true && name.text.trim().isNotEmpty) {
    await state.put(
      list,
      item.copyWith(name: name.text.trim(), quantity: qty.text.trim()),
    );
  }
}

class _AddBar extends StatelessWidget {
  const _AddBar({
    required this.name,
    required this.qty,
    required this.nameFocus,
    required this.onAdd,
  });

  final TextEditingController name;
  final TextEditingController qty;
  final FocusNode nameFocus;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: AppColors.violet.withValues(alpha: 0.10),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: name,
                  focusNode: nameFocus,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => onAdd(),
                  decoration: const InputDecoration(
                    hintText: 'Adicionar item',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 1,
                child: TextField(
                  controller: qty,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => onAdd(),
                  decoration: const InputDecoration(
                    hintText: 'Qtd',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 52,
                child: GradientButton(
                  label: '',
                  icon: Icons.add_rounded,
                  gradient: AppColors.warmGradient,
                  height: 52,
                  onPressed: onAdd,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyList extends StatelessWidget {
  const _EmptyList();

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
              Icons.checklist_rounded,
              color: AppColors.onBackground,
              size: 96,
            ),
            const SizedBox(height: 16),
            Text(
              'Lista vazia',
              style: theme.textTheme.titleMedium?.copyWith(
                color: AppColors.onBackground,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Adicione itens no campo abaixo.',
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

/// Pede um nome e guarda uma cópia da lista para reutilizar depois.
Future<void> saveListDialog(BuildContext context, ShoppingList list) async {
  final state = ShoppingScope.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final ctrl = TextEditingController(text: list.title);
  final name = await showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final exists = state.hasSaved(ctrl.text.trim());
        return AlertDialog(
          icon: const Icon(Icons.bookmark_add_outlined),
          title: const Text('Guardar lista'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Uma cópia da lista fica guardada para você criar outra igual '
                'depois (ex.: no mês que vem). Os itens são guardados '
                'desmarcados.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Nome da lista',
                  helperText: exists
                      ? 'Já existe uma lista com esse nome: ela será atualizada.'
                      : null,
                  helperMaxLines: 2,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: ctrl.text.trim().isEmpty
                  ? null
                  : () => Navigator.pop(ctx, ctrl.text.trim()),
              child: Text(exists ? 'Atualizar' : 'Guardar'),
            ),
          ],
        );
      },
    ),
  );
  if (name == null) return;
  await state.saveAs(list, name);
  messenger.showSnackBar(SnackBar(content: Text('Lista "$name" guardada')));
}
