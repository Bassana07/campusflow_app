import 'package:campusflow/app.dart';
import 'package:campusflow/state/deadlines_controller.dart';
import 'package:campusflow_models/campusflow_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/in_memory_repository.dart';

void main() {
  // Jeudi 10 décembre 2026.
  final now = DateTime(2026, 12, 10, 9);

  Future<DeadlinesController> pumpApp(
    WidgetTester tester,
    InMemoryCampusRepository repo,
  ) async {
    // Écran de référence : 360 × 800 dp.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = DeadlinesController(repo, clock: () => now);
    await tester.pumpWidget(CampusFlowApp(controller: controller));
    await controller.load();
    await tester.pumpAndSettle();
    return controller;
  }

  Finder navItem(String label) => find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      );

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(navItem(label));
    await tester.pumpAndSettle();
  }

  Task sample({
    String id = 'a',
    String title = 'Rendre le TP Dart',
    String course = 'c1',
    DateTime? due,
    bool done = false,
  }) =>
      Task(
        id: id,
        title: title,
        courseId: course,
        dueDate: due ?? DateTime(2026, 12, 10, 23, 59),
        isDone: done,
      );

  group('Échéances', () {
    testWidgets('variante A : ajouter une tâche en 2 appuis', (tester) async {
      final repo = InMemoryCampusRepository();
      await pumpApp(tester, repo);

      expect(find.text('Aucune échéance cette semaine'), findsOneWidget);

      await tester.tap(find.text('Ajouter')); // appui 1 : bouton flottant
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Réviser SQL');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Ajouter')); // appui 2
      await tester.pumpAndSettle();

      expect(find.text('Réviser SQL'), findsOneWidget);
      final stored = repo.storedTasks.single;
      expect(stored.title, 'Réviser SQL');
      expect(stored.dueDate, DateTime(2026, 12, 10, 23, 59));
      expect(stored.reminders, {Reminder.dayBefore, Reminder.dayOf});
    });

    testWidgets('affiche retards puis jours de la semaine', (tester) async {
      final repo = InMemoryCampusRepository(tasks: [
        sample(
          id: 'r',
          title: 'Lire le chapitre 3',
          course: 'c2',
          due: DateTime(2026, 12, 9, 18),
        ),
        sample(),
      ]);
      await pumpApp(tester, repo);

      expect(find.text('En retard'), findsOneWidget);
      expect(find.text('Lire le chapitre 3'), findsOneWidget);
      expect(find.text('Rendre le TP Dart'), findsOneWidget);
      expect(find.textContaining("Aujourd'hui"), findsWidgets);
      expect(find.text('2 à faire sur 2'), findsOneWidget);
    });

    testWidgets('cocher une tâche la marque faite en base', (tester) async {
      final repo = InMemoryCampusRepository(tasks: [sample()]);
      await pumpApp(tester, repo);

      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();

      expect(repo.storedTasks.single.isDone, isTrue);
      expect(find.text('Tout est fait'), findsOneWidget);
    });

    testWidgets('toucher une tâche ouvre sa fiche et on peut la modifier', (tester) async {
      final repo = InMemoryCampusRepository(tasks: [sample()]);
      await pumpApp(tester, repo);

      await tester.tap(find.text('Rendre le TP Dart'));
      await tester.pumpAndSettle();
      expect(find.text('Modifier la tâche'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Titre'),
        'Rendre le TP Flutter',
      );
      await tester.pump();
      final save = find.widgetWithText(FilledButton, 'Enregistrer');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(repo.storedTasks.single.title, 'Rendre le TP Flutter');
      expect(find.text('Rendre le TP Flutter'), findsOneWidget);
    });

    testWidgets('variante B : saisie rapide au jour sélectionné', (tester) async {
      final repo = InMemoryCampusRepository();
      await pumpApp(tester, repo);

      await tester.tap(find.text('B Semaine'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Préparer l’exposé');
      await tester.pump();
      await tester.tap(find.byTooltip('Ajouter la tâche'));
      await tester.pumpAndSettle();

      expect(find.text('Préparer l’exposé'), findsOneWidget);
      expect(repo.storedTasks.single.dueDate, DateTime(2026, 12, 10, 23, 59));
    });

    testWidgets('variante C : une carte par cours', (tester) async {
      final repo = InMemoryCampusRepository();
      await pumpApp(tester, repo);

      await tester.tap(find.text('C Cours'));
      await tester.pumpAndSettle();

      expect(find.text('Programmation mobile'), findsOneWidget);
      expect(find.text('Bases de données'), findsOneWidget);
      expect(repo.storedSettings['variant'], 'course');
    });
  });

  group('navigation', () {
    testWidgets('4 onglets dans la barre du bas', (tester) async {
      await pumpApp(tester, InMemoryCampusRepository());

      for (final label in ['Échéances', 'Agenda', 'Cours', 'Moi']) {
        expect(navItem(label), findsOneWidget);
      }
    });

    testWidgets("le logo est affiché dans la barre du haut", (tester) async {
      await pumpApp(tester, InMemoryCampusRepository());
      expect(find.byType(Image), findsWidgets);
    });

    testWidgets('Agenda : choisir un jour affiche ses tâches', (tester) async {
      final semantics = tester.ensureSemantics(); // pour bySemanticsLabel
      addTearDown(semantics.dispose);
      final repo = InMemoryCampusRepository(tasks: [
        sample(),
        sample(
          id: 'b',
          title: 'Quiz de bases de données',
          course: 'c2',
          due: DateTime(2026, 12, 11, 8),
        ),
      ]);
      await pumpApp(tester, repo);

      await openTab(tester, 'Agenda');
      expect(find.text('Décembre 2026'), findsOneWidget);
      expect(find.text('Rendre le TP Dart'), findsOneWidget); // aujourd'hui
      expect(find.text('Quiz de bases de données'), findsNothing);

      await tester.tap(find.bySemanticsLabel(RegExp('Vendredi 11 décembre')));
      await tester.pumpAndSettle();
      expect(find.text('Quiz de bases de données'), findsOneWidget);
    });

    testWidgets('Agenda : mois suivant', (tester) async {
      await pumpApp(tester, InMemoryCampusRepository());
      await openTab(tester, 'Agenda');

      await tester.tap(find.byTooltip('Mois suivant'));
      await tester.pumpAndSettle();

      expect(find.text('Janvier 2027'), findsOneWidget);
    });
  });

  group('cours', () {
    testWidgets('créer un cours depuis l’onglet Cours', (tester) async {
      final repo = InMemoryCampusRepository();
      await pumpApp(tester, repo);
      await openTab(tester, 'Cours');

      await tester.tap(find.text('Nouveau cours'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Nom du cours'),
        'Réseaux informatiques',
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Ajouter le cours'));
      await tester.pumpAndSettle();

      expect(find.text('Réseaux informatiques'), findsOneWidget);
      expect(repo.storedCourses.map((c) => c.name), contains('Réseaux informatiques'));
      expect(repo.storedUser.courseIds.length, 3);
    });

    testWidgets('supprimer un cours demande confirmation et emporte ses tâches',
        (tester) async {
      final repo = InMemoryCampusRepository(tasks: [sample()]);
      await pumpApp(tester, repo);
      await openTab(tester, 'Cours');

      await tester.tap(find.text('Programmation mobile'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Supprimer le cours'));
      await tester.pumpAndSettle();

      expect(find.text('Supprimer ce cours ?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
      await tester.pumpAndSettle();

      expect(repo.storedCourses.map((c) => c.id), ['c2']);
      expect(repo.storedTasks, isEmpty);
    });
  });

  group('recherche', () {
    testWidgets('trouve une tâche sans tenir compte des accents', (tester) async {
      final repo = InMemoryCampusRepository(tasks: [
        sample(title: 'Réviser le modèle relationnel'),
        sample(id: 'b', title: 'Rendre le TP'),
      ]);
      await pumpApp(tester, repo);

      await tester.tap(find.byTooltip('Rechercher'));
      await tester.pumpAndSettle();
      expect(find.text('2 résultats'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'reviser');
      await tester.pumpAndSettle();

      expect(find.text('1 résultat'), findsOneWidget);
      expect(find.text('Réviser le modèle relationnel'), findsOneWidget);
      expect(find.text('Rendre le TP'), findsNothing);
    });
  });

  group('profil', () {
    testWidgets('affiche le profil et mémorise les rappels par défaut', (tester) async {
      final repo = InMemoryCampusRepository();
      await pumpApp(tester, repo);
      await openTab(tester, 'Moi');

      expect(find.text('Amina Traoré'), findsOneWidget);
      expect(find.text('CampusFlow'), findsWidgets);

      // Décocher « La veille à 18h » dans les réglages.
      await tester.ensureVisible(find.widgetWithText(FilterChip, 'La veille à 18h'));
      await tester.tap(find.widgetWithText(FilterChip, 'La veille à 18h'));
      await tester.pumpAndSettle();

      expect(repo.storedSettings['defaultReminders'], '2'); // jour J seulement
    });
  });
}
