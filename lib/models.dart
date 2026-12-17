/// Modèles de données : une liste contient des éléments à cocher.
class ListItem {
  ListItem({required this.id, required this.text, this.checked = false});

  final String id;
  String text;
  bool checked;

  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'checked': checked};

  factory ListItem.fromJson(Map<String, dynamic> json) => ListItem(
        id: json['id'] as String,
        text: (json['text'] as String?) ?? '',
        checked: (json['checked'] as bool?) ?? false,
      );
}

class Checklist {
  Checklist({required this.id, required this.title, List<ListItem>? items})
      : items = items ?? <ListItem>[];

  final String id;
  String title;
  final List<ListItem> items;

  int get checkedCount => items.where((i) => i.checked).length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'items': items.map((i) => i.toJson()).toList(),
      };

  factory Checklist.fromJson(Map<String, dynamic> json) => Checklist(
        id: json['id'] as String,
        title: (json['title'] as String?) ?? '',
        items: ((json['items'] as List?) ?? const [])
            .map((e) => ListItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

/// Texte affiché sous chaque titre, ex. « 12 sur 20 cochés ».
String progressLabel(Checklist list) {
  final total = list.items.length;
  if (total == 0) return 'Liste vide';
  final done = list.checkedCount;
  return '$done sur $total ${done == 1 ? 'coché' : 'cochés'}';
}
