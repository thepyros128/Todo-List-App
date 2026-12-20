import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mes_listes/main.dart';
import 'package:mes_listes/models.dart';
import 'package:mes_listes/store.dart';
import 'package:mes_listes/widgets/bidi.dart';
import 'package:mes_listes/version.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Simule un redémarrage complet : on repart uniquement des données
/// enregistrées sur le « disque ».
const String kDemoTitle = 'Voyage';
const List<String> kDemoItems = [
  'Passeport',
  'Pyjama',
  'Costume',
  'Chargeur',
  'Brosse à dents',
  'Dentifrice',
  'ספר',
  'Lampe',
];

Future<ListsStore> restart(Map<String, Object> disk) async {
  SharedPreferences.resetStatic();
  SharedPreferences.setMockInitialValues(disk);
  final prefs = await SharedPreferences.getInstance();
  return ListsStore.load(prefs, seeds: {kDemoTitle: kDemoItems});
}

Future<Map<String, Object>> disk() async {
  final prefs = await SharedPreferences.getInstance();
  return {
    for (final k in prefs.getKeys()) k: prefs.get(k)!,
  };
}

Future<ListsStore> freshInstall() => restart({});

Future<void> goBack(WidgetTester tester) async {
  final back = find.byType(BackButton);
  if (back.evaluate().isNotEmpty) {
    await tester.tap(back.first);
  } else {
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
  }
}

void phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

void main() {
  test('la version affichée correspond à pubspec.yaml', () {
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(line.split(':')[1].trim().split('+').first, appVersion);
  });

  group('Liste préinstallée', () {
    test('liste de départ dans l\'ordre, toute décochée', () async {
      final store = await freshInstall();
      expect(store.lists, hasLength(1));
      final valise = store.lists.single;
      expect(valise.title, 'Voyage');
      expect(valise.items.map((i) => i.text).toList(), kDemoItems);
      expect(valise.items, hasLength(8));
      expect(valise.items.where((i) => i.checked), isEmpty);
      expect(valise.items.map((i) => i.text), contains('Lampe'));
      expect(progressLabel(valise), '0 sur 8 cochés');
    });

    test('supprimée, elle ne réapparaît pas au redémarrage', () async {
      final store = await freshInstall();
      await store.deleteList(store.lists.single.id);
      final again = await restart(await disk());
      expect(again.lists, isEmpty);
    });

    test('modifiable comme les autres listes', () async {
      final store = await freshInstall();
      final v = store.lists.single;
      await store.renameList(v.id, 'Voyage Paris');
      await store.addItem(v.id, 'Passeport');
      await store.editItem(v.id, v.items.first.id, 'Passeports');
      final again = await restart(await disk());
      final r = again.lists.single;
      expect(r.title, 'Voyage Paris');
      expect(r.items.first.text, 'Passeports');
      expect(r.items.last.text, 'Passeport');
      expect(r.items, hasLength(9));
    });
  });

  group('Sauvegarde', () {
    test('cases, ordre et titres conservés après redémarrage', () async {
      final store = await freshInstall();
      final v = store.lists.single;
      final pyjamaId = v.items[1].id;
      await store.toggleItem(v.id, pyjamaId);
      await store.toggleItem(v.id, v.items[7].id); // Lampe
      await store.reorderItems(v.id, 3, 0); // Chargeur en premier
      final courses = await store.createList('Courses');
      await store.addItem(courses!.id, 'חלב');

      final again = await restart(await disk());
      final r = again.lists.first;
      expect(r.items.first.text, 'Chargeur');
      expect(r.items.firstWhere((i) => i.id == pyjamaId).checked, isTrue);
      expect(r.items.firstWhere((i) => i.text == 'Lampe').checked, isTrue);
      expect(r.checkedCount, 2);
      expect(again.lists[1].title, 'Courses');
      expect(again.lists[1].items.single.text, 'חלב');
    });

    test('cocher ne change pas l\'ordre', () async {
      final store = await freshInstall();
      final v = store.lists.single;
      final before = v.items.map((i) => i.id).toList();
      for (final i in [2, 4, 6]) {
        await store.toggleItem(v.id, v.items[i].id);
      }
      expect(v.items.map((i) => i.id).toList(), before);
    });

    test('données illisibles mises de côté, jamais écrasées', () async {
      final store = await restart({ListsStore.storageKey: '{oups'});
      expect(store.lists, isEmpty);
      final d = await disk();
      expect(d[ListsStore.corruptBackupKey], '{oups');
    });
  });

  group('Tout décocher', () {
    test('agit uniquement sur la liste ouverte, et Annuler restaure', () async {
      final store = await freshInstall();
      final v = store.lists.single;
      final c = (await store.createList('Courses'))!;
      await store.addItem(c.id, 'Lait');
      await store.toggleItem(c.id, c.items.single.id);
      await store.toggleItem(v.id, v.items[0].id);
      await store.toggleItem(v.id, v.items[5].id);

      final previous = await store.uncheckAll(v.id);
      expect(previous, hasLength(2));
      expect(v.checkedCount, 0);
      expect(v.items, hasLength(8)); // éléments conservés
      expect(c.checkedCount, 1); // l'autre liste garde ses cases

      await store.restoreChecks(v.id, previous);
      expect(v.items[0].checked && v.items[5].checked, isTrue);
      expect(v.checkedCount, 2);
    });
  });

  test('sens d\'écriture : hébreu de droite à gauche', () {
    expect(directionOf('ספר'), TextDirection.rtl);
        expect(directionOf('Pyjama'), TextDirection.ltr);
    expect(directionOf('2 ספרים'), TextDirection.rtl);
  });

  group('Interface', () {
    testWidgets('toucher le titre ouvre la liste ; case et texte cochent',
        (tester) async {
      phoneSize(tester);
      final store = await freshInstall();
      await tester.pumpWidget(MesListesApp(store: store));

      expect(find.text('Voyage'), findsOneWidget);
      expect(find.text('0 sur 8 cochés'), findsOneWidget);
      expect(find.text('Nouvelle liste'), findsOneWidget);

      await tester.tap(find.text('Voyage'));
      await tester.pumpAndSettle();
      expect(find.text('Passeport'), findsOneWidget);
      expect(find.text('Tout décocher'), findsOneWidget);

      // Toucher le texte
      await tester.tap(find.text('Pyjama'));
      await tester.pump();
      // Toucher la case
      await tester.tap(find.byType(Checkbox).first);
      await tester.pump();
      expect(store.lists.single.checkedCount, 2);
      expect(find.text('2 sur 8 cochés'), findsOneWidget);

      // Retoucher le texte décoche
      await tester.tap(find.text('Pyjama'));
      await tester.pump();
      expect(store.lists.single.items[1].checked, isFalse);

      // Hébreu affiché de droite à gauche
      await tester.scrollUntilVisible(find.text('ספר'), 200,
          scrollable: find.byType(Scrollable).first);
      final heb = tester.widget<Text>(find.text('ספר'));
      expect(heb.textDirection, TextDirection.rtl);

      // Retour à l'accueil : progression à jour
      await goBack(tester);
      await tester.pumpAndSettle();
      expect(find.text('1 sur 8 coché'), findsOneWidget);
    });

    testWidgets('Tout décocher + Annuler, sans toucher aux autres listes',
        (tester) async {
      phoneSize(tester);
      final store = await freshInstall();
      await tester.pumpWidget(MesListesApp(store: store));

      // Créer « Courses » avec un élément coché
      await tester.tap(find.text('Nouvelle liste'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Courses');
      await tester.tap(find.text('Créer'));
      await tester.pumpAndSettle();
      expect(find.text('Courses'), findsWidgets); // liste ouverte
      await tester.enterText(find.byType(TextField), 'Lait');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lait'));
      await tester.pump();
      await goBack(tester);
      await tester.pumpAndSettle();
      expect(find.text('1 sur 1 coché'), findsOneWidget);

      // Valise : cocher 2 éléments puis tout décocher
      await tester.tap(find.text('Voyage'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pyjama'));
      await tester.tap(find.text('Costume'));
      await tester.pump();
      expect(find.text('2 sur 8 cochés'), findsOneWidget);

      await tester.tap(find.text('Tout décocher'));
      await tester.pumpAndSettle();
      expect(find.text('0 sur 8 cochés'), findsOneWidget);
      expect(find.text('Annuler'), findsOneWidget);
      expect(find.text('Pyjama'), findsOneWidget); // éléments conservés

      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(find.text('2 sur 8 cochés'), findsOneWidget);

      // Re-décocher, et le bouton Annuler disparaît tout seul
      await tester.tap(find.text('Tout décocher'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
      expect(find.text('Annuler'), findsNothing);

      await goBack(tester);
      await tester.pumpAndSettle();
      expect(find.text('0 sur 8 cochés'), findsOneWidget);
      expect(find.text('1 sur 1 coché'), findsOneWidget); // Courses intacte

      // Après « redémarrage », tout est pareil
      final saved = jsonDecode(
              (await disk())[ListsStore.storageKey] as String)
          as Map<String, dynamic>;
      expect((saved['lists'] as List), hasLength(2));
      final again = await restart(await disk());
      expect(again.lists[0].checkedCount, 0);
      expect(again.lists[1].checkedCount, 1);
    });

    testWidgets('supprimer une liste demande confirmation', (tester) async {
      phoneSize(tester);
      final store = await freshInstall();
      await tester.pumpWidget(MesListesApp(store: store));

      await tester.tap(find.byTooltip('Options de la liste'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supprimer'));
      await tester.pumpAndSettle();
      expect(find.text('Supprimer la liste ?'), findsOneWidget);

      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(store.lists, hasLength(1));

      await tester.tap(find.byTooltip('Options de la liste'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supprimer'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
      await tester.pumpAndSettle();
      expect(store.lists, isEmpty);
      expect(find.text('Voyage'), findsNothing);
    });

    testWidgets('renommer une liste', (tester) async {
      phoneSize(tester);
      final store = await freshInstall();
      await tester.pumpWidget(MesListesApp(store: store));
      await tester.tap(find.byTooltip('Options de la liste'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Renommer'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Voyage Londres');
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(find.text('Voyage Londres'), findsOneWidget);
    });
  });
}
