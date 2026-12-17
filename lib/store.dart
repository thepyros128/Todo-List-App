import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

const int kMaxTitleLength = 80;
const int kMaxItemLength = 200;

/// Contient toutes les listes et les sauvegarde après chaque modification.
///
/// Les données sont stockées dans un seul JSON. Les listes de départ (`seeds`)
/// ne sont créées qu'au tout premier lancement : supprimées, elles ne reviennent pas.
class ListsStore extends ChangeNotifier {
  ListsStore._(this._prefs);

  static const String storageKey = 'mes_listes_data_v1';
  static const String corruptBackupKey = 'mes_listes_data_corrompu';

  final SharedPreferences _prefs;
  final List<Checklist> lists = [];
  int _counter = 0;

  static Future<ListsStore> load(SharedPreferences prefs,
      {Map<String, List<String>> seeds = const {}}) async {
    final store = ListsStore._(prefs);
    final raw = prefs.getString(storageKey);
    if (raw == null) {
      seeds.forEach((title, items) => store.lists.add(store._seed(title, items)));
      await store._save();
    } else {
      try {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        store.lists.addAll(((data['lists'] as List?) ?? const [])
            .map((e) => Checklist.fromJson(Map<String, dynamic>.from(e as Map))));
      } catch (_) {
        // Données illisibles : on les met de côté au lieu de les écraser.
        await prefs.setString(corruptBackupKey, raw);
      }
    }
    return store;
  }

  Checklist _seed(String title, List<String> items) => Checklist(
        id: _newId(),
        title: title,
        items: [for (final t in items) ListItem(id: _newId(), text: t)],
      );

  String _newId() => '${DateTime.now().microsecondsSinceEpoch}_${_counter++}';

  String encode() => jsonEncode({
        'version': 1,
        'lists': lists.map((l) => l.toJson()).toList(),
      });

  Future<void> _save() => _prefs.setString(storageKey, encode());

  Future<void> _changed() {
    notifyListeners();
    return _save();
  }

  static String clean(String text, int max) {
    final t = text.trim().replaceAll(RegExp(r'\s+'), ' ');
    return t.length > max ? t.substring(0, max) : t;
  }

  Checklist? byId(String id) {
    for (final l in lists) {
      if (l.id == id) return l;
    }
    return null;
  }

  // ---------- Listes ----------

  Future<Checklist?> createList(String title) async {
    final t = clean(title, kMaxTitleLength);
    if (t.isEmpty) return null;
    final list = Checklist(id: _newId(), title: t);
    lists.add(list);
    await _changed();
    return list;
  }

  Future<void> renameList(String id, String title) async {
    final list = byId(id);
    final t = clean(title, kMaxTitleLength);
    if (list == null || t.isEmpty) return;
    list.title = t;
    await _changed();
  }

  Future<void> deleteList(String id) async {
    lists.removeWhere((l) => l.id == id);
    await _changed();
  }

  // ---------- Éléments ----------

  Future<void> addItem(String listId, String text) async {
    final list = byId(listId);
    final t = clean(text, kMaxItemLength);
    if (list == null || t.isEmpty) return;
    list.items.add(ListItem(id: _newId(), text: t));
    await _changed();
  }

  Future<void> editItem(String listId, String itemId, String text) async {
    final t = clean(text, kMaxItemLength);
    final item = _item(listId, itemId);
    if (item == null || t.isEmpty) return;
    item.text = t;
    await _changed();
  }

  /// Coche ou décoche, sans changer la place de l'élément.
  Future<void> toggleItem(String listId, String itemId) async {
    final item = _item(listId, itemId);
    if (item == null) return;
    item.checked = !item.checked;
    await _changed();
  }

  /// Supprime un élément et renvoie sa position (pour « Annuler »).
  Future<int> deleteItem(String listId, String itemId) async {
    final list = byId(listId);
    if (list == null) return -1;
    final index = list.items.indexWhere((i) => i.id == itemId);
    if (index < 0) return -1;
    list.items.removeAt(index);
    await _changed();
    return index;
  }

  Future<void> insertItem(String listId, int index, ListItem item) async {
    final list = byId(listId);
    if (list == null) return;
    list.items.insert(index.clamp(0, list.items.length), item);
    await _changed();
  }

  /// Index au format de ReorderableListView.onReorder.
  Future<void> reorderItems(String listId, int oldIndex, int newIndex) async {
    final list = byId(listId);
    if (list == null) return;
    if (newIndex > oldIndex) newIndex -= 1;
    final item = list.items.removeAt(oldIndex);
    list.items.insert(newIndex, item);
    await _changed();
  }

  /// Décoche tous les éléments de CETTE liste uniquement.
  /// Renvoie les identifiants qui étaient cochés (pour « Annuler »).
  Future<Set<String>> uncheckAll(String listId) async {
    final list = byId(listId);
    if (list == null) return {};
    final previously = {for (final i in list.items) if (i.checked) i.id};
    if (previously.isEmpty) return previously;
    for (final i in list.items) {
      i.checked = false;
    }
    await _changed();
    return previously;
  }

  Future<void> restoreChecks(String listId, Set<String> checkedIds) async {
    final list = byId(listId);
    if (list == null) return;
    for (final i in list.items) {
      if (checkedIds.contains(i.id)) i.checked = true;
    }
    await _changed();
  }

  ListItem? _item(String listId, String itemId) {
    final list = byId(listId);
    if (list == null) return null;
    for (final i in list.items) {
      if (i.id == itemId) return i;
    }
    return null;
  }
}
