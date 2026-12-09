import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

class ShoppingItem {
  ShoppingItem({
    String? id,
    required this.name,
    this.quantity = '',
    this.bought = false,
  }) : id = id ?? _uuid.v4();

  final String id;
  final String name;

  /// Texto livre: "2", "1 kg", "3 caixas"...
  final String quantity;
  final bool bought;

  ShoppingItem copyWith({String? name, String? quantity, bool? bought}) =>
      ShoppingItem(
        id: id,
        name: name ?? this.name,
        quantity: quantity ?? this.quantity,
        bought: bought ?? this.bought,
      );

  /// Cópia nova, desmarcada (para guardar ou reutilizar).
  ShoppingItem fresh() => ShoppingItem(name: name, quantity: quantity);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'quantity': quantity,
    'bought': bought,
  };

  factory ShoppingItem.fromJson(Map<String, dynamic> j) => ShoppingItem(
    id: j['id'] as String,
    name: j['name'] as String,
    quantity: (j['quantity'] as String?) ?? '',
    bought: (j['bought'] as bool?) ?? false,
  );
}

List<ShoppingItem> _itemsFrom(Object? raw) => ((raw as List?) ?? const [])
    .map((i) => ShoppingItem.fromJson(i as Map<String, dynamic>))
    .toList();

/// Uma lista em uso, com título livre (Mercado, Farmácia, Viagem...).
class ShoppingList {
  ShoppingList({
    String? id,
    required this.title,
    List<ShoppingItem>? items,
    DateTime? createdAt,
  }) : id = id ?? _uuid.v4(),
       items = items ?? [],
       createdAt = createdAt ?? DateTime.now();

  final String id;
  String title;
  final List<ShoppingItem> items;
  final DateTime createdAt;

  /// Ainda não comprados primeiro (na ordem em que foram adicionados),
  /// depois os comprados.
  List<ShoppingItem> get sortedItems => [
    ...items.where((i) => !i.bought),
    ...items.where((i) => i.bought),
  ];

  int get boughtCount => items.where((i) => i.bought).length;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'createdAt': createdAt.toIso8601String(),
    'items': items.map((i) => i.toJson()).toList(),
  };

  factory ShoppingList.fromJson(Map<String, dynamic> j) => ShoppingList(
    id: j['id'] as String,
    title: j['title'] as String,
    createdAt: DateTime.parse(j['createdAt'] as String),
    items: _itemsFrom(j['items']),
  );
}

/// Uma lista guardada para reutilizar depois (ex.: "Compras do mês").
class SavedList {
  SavedList({
    String? id,
    required this.name,
    required this.items,
    required this.savedAt,
  }) : id = id ?? _uuid.v4();

  final String id;
  final String name;
  final List<ShoppingItem> items;
  final DateTime savedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'savedAt': savedAt.toIso8601String(),
    'items': items.map((i) => i.toJson()).toList(),
  };

  factory SavedList.fromJson(Map<String, dynamic> j) => SavedList(
    id: j['id'] as String,
    name: j['name'] as String,
    savedAt: DateTime.parse(j['savedAt'] as String),
    items: _itemsFrom(j['items']),
  );
}

/// Listas em uso + listas guardadas, salvas no aparelho.
class ShoppingState extends ChangeNotifier {
  static const _key = 'shopping_v2';
  static const _oldKey = 'shopping_v1';

  final List<ShoppingList> lists = [];
  final List<SavedList> saved = [];

  ShoppingList? byId(String id) => lists.where((l) => l.id == id).firstOrNull;

  /// Itens ainda não comprados, somando todas as listas.
  int get pendingCount =>
      lists.fold(0, (n, l) => n + l.items.length - l.boughtCount);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null) {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      lists.addAll(
        ((j['lists'] as List?) ?? const []).map(
          (l) => ShoppingList.fromJson(l as Map<String, dynamic>),
        ),
      );
      saved.addAll(_savedFrom(j));
      notifyListeners();
      return;
    }
    // Formato antigo: uma única lista atual + listas guardadas.
    final old = prefs.getString(_oldKey);
    if (old == null) return;
    final j = jsonDecode(old) as Map<String, dynamic>;
    final items = _itemsFrom(j['items']);
    if (items.isNotEmpty) {
      lists.add(
        ShoppingList(
          title: (j['currentName'] as String?) ?? 'Mercado',
          items: items,
        ),
      );
    }
    saved.addAll(_savedFrom(j));
    await _save();
    await prefs.remove(_oldKey);
  }

  static Iterable<SavedList> _savedFrom(Map<String, dynamic> j) =>
      ((j['saved'] as List?) ?? const []).map(
        (s) => SavedList.fromJson(s as Map<String, dynamic>),
      );

  Future<void> _save() async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'lists': lists.map((l) => l.toJson()).toList(),
        'saved': saved.map((s) => s.toJson()).toList(),
      }),
    );
  }

  // ---- Listas ----

  /// Cria uma lista nova no topo e a devolve.
  Future<ShoppingList> createList(
    String title, {
    List<ShoppingItem> items = const [],
  }) async {
    final list = ShoppingList(title: title.trim(), items: [...items]);
    lists.insert(0, list);
    await _save();
    return list;
  }

  Future<void> renameList(ShoppingList list, String title) {
    list.title = title.trim();
    return _save();
  }

  /// Apaga e devolve a posição que a lista ocupava.
  Future<int> deleteList(ShoppingList list) async {
    final i = lists.indexWhere((l) => l.id == list.id);
    if (i >= 0) lists.removeAt(i);
    await _save();
    return i;
  }

  Future<void> restoreList(ShoppingList list, int at) {
    lists.insert(at.clamp(0, lists.length), list);
    return _save();
  }

  // ---- Itens de uma lista ----

  Future<void> add(ShoppingList list, String name, String quantity) {
    list.items.add(ShoppingItem(name: name.trim(), quantity: quantity.trim()));
    return _save();
  }

  /// Substitui o item com o mesmo id; se não existir mais, adiciona de volta
  /// na posição [at] (usado pelo "Desfazer").
  Future<void> put(ShoppingList list, ShoppingItem item, {int? at}) {
    final items = list.items;
    final i = items.indexWhere((x) => x.id == item.id);
    if (i >= 0) {
      items[i] = item;
    } else {
      items.insert((at ?? items.length).clamp(0, items.length), item);
    }
    return _save();
  }

  Future<void> toggle(ShoppingList list, ShoppingItem item) =>
      put(list, item.copyWith(bought: !item.bought));

  /// Remove e devolve a posição que o item ocupava.
  Future<int> remove(ShoppingList list, ShoppingItem item) async {
    final i = list.items.indexWhere((x) => x.id == item.id);
    if (i >= 0) list.items.removeAt(i);
    await _save();
    return i;
  }

  Future<List<ShoppingItem>> removeBought(ShoppingList list) async {
    final removed = list.items.where((i) => i.bought).toList();
    list.items.removeWhere((i) => i.bought);
    await _save();
    return removed;
  }

  Future<void> uncheckAll(ShoppingList list) async {
    final items = list.items;
    for (var k = 0; k < items.length; k++) {
      items[k] = items[k].copyWith(bought: false);
    }
    await _save();
  }

  // ---- Listas guardadas ----

  /// Guarda uma cópia da lista (todos os itens desmarcados).
  /// Se já existe uma guardada com o mesmo nome, ela é atualizada.
  Future<void> saveAs(ShoppingList list, String name) {
    final idx = saved.indexWhere(
      (s) => s.name.toLowerCase() == name.toLowerCase(),
    );
    final s = SavedList(
      id: idx >= 0 ? saved[idx].id : null,
      name: name,
      items: list.items.map((i) => i.fresh()).toList(),
      savedAt: DateTime.now(),
    );
    if (idx >= 0) {
      saved[idx] = s;
    } else {
      saved.insert(0, s);
    }
    return _save();
  }

  bool hasSaved(String name) =>
      saved.any((s) => s.name.toLowerCase() == name.toLowerCase());

  /// Cria uma lista nova a partir de uma guardada (tudo desmarcado).
  Future<ShoppingList> useSaved(SavedList s) =>
      createList(s.name, items: s.items.map((i) => i.fresh()).toList());

  Future<void> deleteSaved(SavedList list) {
    saved.removeWhere((s) => s.id == list.id);
    return _save();
  }

  Future<void> restoreSaved(SavedList list, int at) {
    saved.insert(at.clamp(0, saved.length), list);
    return _save();
  }
}

class ShoppingScope extends InheritedNotifier<ShoppingState> {
  const ShoppingScope({
    super.key,
    required ShoppingState state,
    required super.child,
  }) : super(notifier: state);

  static ShoppingState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShoppingScope>()!.notifier!;
}
