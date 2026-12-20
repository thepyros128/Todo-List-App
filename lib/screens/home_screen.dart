import 'package:flutter/material.dart';

import '../models.dart';
import '../version.dart';
import '../store.dart';
import '../widgets/bidi.dart';
import '../widgets/dialogs.dart';
import 'list_screen.dart';

/// Écran d'accueil : toutes les listes avec leur progression.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.store});

  final ListsStore store;

  void _open(BuildContext context, Checklist list) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ListScreen(store: store, listId: list.id),
    ));
  }

  Future<void> _newList(BuildContext context) async {
    final title = await showTextDialog(
      context,
      title: 'Nouvelle liste',
      confirmLabel: 'Créer',
      hint: 'Titre de la liste',
      maxLength: kMaxTitleLength,
    );
    if (title == null) return;
    final list = await store.createList(title);
    if (list != null && context.mounted) _open(context, list);
  }

  Future<void> _rename(BuildContext context, Checklist list) async {
    final title = await showTextDialog(
      context,
      title: 'Renommer la liste',
      confirmLabel: 'Enregistrer',
      initial: list.title,
      maxLength: kMaxTitleLength,
    );
    if (title != null) await store.renameList(list.id, title);
  }

  Future<void> _delete(BuildContext context, Checklist list) async {
    final n = list.items.length;
    final ok = await confirmDelete(
      context,
      title: 'Supprimer la liste ?',
      message: 'La liste « ${list.title} » et ses $n '
          '${n > 1 ? 'éléments seront supprimés' : 'élément sera supprimé'} '
          'définitivement.',
    );
    if (ok) await store.deleteList(list.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes listes'),
        actions: [
          IconButton(
            tooltip: 'Version',
            icon: const Icon(Icons.info_outline),
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: 'Mes listes',
              applicationVersion: 'Version $appVersion',
              applicationLegalese: 'Listes à cocher, hors ligne.',
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _newList(context),
        icon: const Icon(Icons.add),
        label: const Text('Nouvelle liste'),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (store.lists.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Aucune liste.\nAppuyez sur « Nouvelle liste » pour commencer.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
            itemCount: store.lists.length,
            itemBuilder: (context, i) {
              final list = store.lists[i];
              return _ListCard(
                list: list,
                onOpen: () => _open(context, list),
                onRename: () => _rename(context, list),
                onDelete: () => _delete(context, list),
              );
            },
          );
        },
      ),
    );
  }
}

class _ListCard extends StatelessWidget {
  const _ListCard({
    required this.list,
    required this.onOpen,
    required this.onRename,
    required this.onDelete,
  });

  final Checklist list;
  final VoidCallback onOpen;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = list.items.length;
    final done = list.checkedCount;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AutoDirText(
                      list.title,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      progressLabel(list),
                      style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: total == 0 ? 0 : done / total,
                        minHeight: 6,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Options de la liste',
                onSelected: (v) => v == 'rename' ? onRename() : onDelete(),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'rename',
                    child: ListTile(
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Renommer'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(Icons.delete_outline),
                      title: Text('Supprimer'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
