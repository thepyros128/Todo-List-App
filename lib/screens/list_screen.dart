import 'dart:async';

import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../widgets/bidi.dart';
import '../widgets/dialogs.dart';

/// Écran d'une liste : éléments à cocher, ajout, modification, réordonnancement.
class ListScreen extends StatefulWidget {
  const ListScreen({super.key, required this.store, required this.listId});

  final ListsStore store;
  final String listId;

  @override
  State<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends State<ListScreen> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  final _addController = TextEditingController();
  final _addFocus = FocusNode();
  final _scroll = ScrollController();
  Timer? _snackTimer;

  ListsStore get store => widget.store;

  @override
  void dispose() {
    _snackTimer?.cancel();
    _addController.dispose();
    _addFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Message en bas d'écran avec bouton « Annuler », masqué après 6 secondes.
  void _showUndo(String message, VoidCallback onUndo) {
    final messenger = _messengerKey.currentState;
    if (messenger == null) return;
    _snackTimer?.cancel();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(message),
      duration: const Duration(seconds: 6),
      action: SnackBarAction(label: 'Annuler', onPressed: onUndo),
    ));
    _snackTimer = Timer(const Duration(seconds: 6), () {
      if (mounted) _messengerKey.currentState?.hideCurrentSnackBar();
    });
  }

  void _showInfo(String message) {
    final messenger = _messengerKey.currentState;
    if (messenger == null) return;
    _snackTimer?.cancel();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(message), duration: const Duration(seconds: 2)));
  }

  Future<void> _add() async {
    final text = _addController.text;
    if (text.trim().isEmpty) return;
    await store.addItem(widget.listId, text);
    _addController.clear();
    _addFocus.requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _uncheckAll() async {
    final previous = await store.uncheckAll(widget.listId);
    if (previous.isEmpty) {
      _showInfo('Aucune case n\'est cochée.');
      return;
    }
    final n = previous.length;
    _showUndo(
      n == 1 ? '1 case décochée' : '$n cases décochées',
      () => store.restoreChecks(widget.listId, previous),
    );
  }

  Future<void> _edit(ListItem item) async {
    final text = await showTextDialog(
      context,
      title: 'Modifier l\'élément',
      confirmLabel: 'Enregistrer',
      initial: item.text,
      maxLength: kMaxItemLength,
    );
    if (text != null) await store.editItem(widget.listId, item.id, text);
  }

  Future<void> _delete(ListItem item) async {
    final index = await store.deleteItem(widget.listId, item.id);
    if (index < 0) return;
    _showUndo('« ${item.text} » supprimé',
        () => store.insertItem(widget.listId, index, item));
  }

  Future<void> _renameList(Checklist list) async {
    final title = await showTextDialog(
      context,
      title: 'Renommer la liste',
      confirmLabel: 'Enregistrer',
      initial: list.title,
      maxLength: kMaxTitleLength,
    );
    if (title != null) await store.renameList(list.id, title);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final list = store.byId(widget.listId);
        if (list == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Cette liste n\'existe plus.')),
          );
        }
        return ScaffoldMessenger(
          key: _messengerKey,
          child: Scaffold(
            appBar: AppBar(
              title: AutoDirText(list.title,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              actions: [
                TextButton.icon(
                  onPressed: list.items.isEmpty ? null : _uncheckAll,
                  icon: const Icon(Icons.remove_done),
                  label: const Text('Tout décocher'),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Plus d\'options',
                  onSelected: (_) => _renameList(list),
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                        value: 'rename', child: Text('Renommer la liste')),
                  ],
                ),
              ],
            ),
            body: Column(
              children: [
                _ProgressHeader(list: list),
                Expanded(
                  child: list.items.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Text(
                              'Aucun élément.\nAjoutez-en un ci-dessous.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ReorderableListView.builder(
                          scrollController: _scroll,
                          buildDefaultDragHandles: false,
                          padding: const EdgeInsets.only(bottom: 16),
                          itemCount: list.items.length,
                          onReorder: (a, b) =>
                              store.reorderItems(list.id, a, b),
                          itemBuilder: (context, i) {
                            final item = list.items[i];
                            return _ItemRow(
                              key: ValueKey(item.id),
                              item: item,
                              index: i,
                              onToggle: () =>
                                  store.toggleItem(list.id, item.id),
                              onEdit: () => _edit(item),
                              onDelete: () => _delete(item),
                            );
                          },
                        ),
                ),
                _AddBar(
                  controller: _addController,
                  focusNode: _addFocus,
                  onAdd: _add,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader({required this.list});

  final Checklist list;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = list.items.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        children: [
          Text(progressLabel(list),
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(width: 12),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : list.checkedCount / total,
                minHeight: 6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    super.key,
    required this.item,
    required this.index,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final ListItem item;
  final int index;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.surface,
      child: InkWell(
        onTap: onToggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: [
              const SizedBox(width: 4),
              Checkbox(value: item.checked, onChanged: (_) => onToggle()),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: AutoDirText(
                    item.text,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      decoration:
                          item.checked ? TextDecoration.lineThrough : null,
                      color: item.checked ? scheme.onSurfaceVariant : null,
                    ),
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Options de l\'élément',
                icon: const Icon(Icons.more_vert),
                onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Modifier')),
                  PopupMenuItem(value: 'delete', child: Text('Supprimer')),
                ],
              ),
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.fromLTRB(4, 12, 12, 12),
                  child: Icon(Icons.drag_handle,
                      semanticLabel: 'Déplacer l\'élément'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddBar extends StatelessWidget {
  const _AddBar({
    required this.controller,
    required this.focusNode,
    required this.onAdd,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
          child: Row(
            children: [
              Expanded(
                child: AutoDirTextField(
                  controller: controller,
                  focusNode: focusNode,
                  maxLength: kMaxItemLength,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onAdd(),
                  decoration: const InputDecoration(
                    hintText: 'Ajouter un élément',
                    border: InputBorder.none,
                    counterText: '',
                  ),
                ),
              ),
              IconButton.filled(
                tooltip: 'Ajouter',
                onPressed: onAdd,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
