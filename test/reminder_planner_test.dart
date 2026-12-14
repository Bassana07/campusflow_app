import 'package:campusflow/reminders/reminder_planner.dart';
import 'package:campusflow_models/campusflow_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Jeudi 10 décembre 2026, 9 h.
  final now = DateTime(2026, 12, 10, 9);

  Task task({
    DateTime? due,
    Set<Reminder> reminders = const {Reminder.dayBefore, Reminder.dayOf},
    bool done = false,
  }) =>
      Task(
        id: 't1',
        title: 'Rendre le TP',
        courseId: 'c1',
        dueDate: due ?? DateTime(2026, 12, 11, 12),
        reminders: reminders,
        isDone: done,
      );

  List<PlannedReminder> plan(Task t) =>
      planReminders(t, courseName: 'Programmation mobile', now: now);

  group('identifiants', () {
    test('stableHash : valeur de référence FNV-1a (30 bits)', () {
      // FNV-1a 32 bits de "a" = 0xe40c292c.
      expect(stableHash('a'), 0xe40c292c & 0x3fffffff);
    });

    test('stableHash : même entrée, même sortie', () {
      expect(stableHash('t1766-3'), stableHash('t1766-3'));
      expect(stableHash('t1'), isNot(stableHash('t2')));
    });

    test('les identifiants tiennent dans un entier Android (31 bits)', () {
      for (final id in ['a', 't1', 'demo-2', 't1796886296777-12', 'é' * 40]) {
        for (final r in Reminder.values) {
          final n = reminderId(id, r);
          expect(n, inInclusiveRange(0, 0x7fffffff));
        }
      }
    });

    test('un identifiant par rappel, tous distincts', () {
      final ids = reminderIdsFor('t1');
      expect(ids.length, Reminder.values.length);
      expect(ids.toSet().length, ids.length);
    });
  });

  group('planReminders', () {
    test('veille 18 h + jour J 8 h pour une échéance demain midi', () {
      final p = plan(task());
      expect(p.map((r) => r.at), [
        DateTime(2026, 12, 10, 18),
        DateTime(2026, 12, 11, 8),
      ]);
      expect(p.first.title, 'À rendre demain');
      expect(p.last.title, "À rendre aujourd'hui");
      expect(p.first.body, 'Rendre le TP · Programmation mobile · 12h00');
    });

    test('un rappel déjà passé est ignoré', () {
      final late = planReminders(
        task(),
        courseName: 'X',
        now: DateTime(2026, 12, 10, 19),
      );
      expect(late.map((r) => r.at), [DateTime(2026, 12, 11, 8)]);
    });

    test("le rappel « jour J 8 h » n'a pas de sens pour une échéance à 8 h", () {
      final p = plan(task(due: DateTime(2026, 12, 11, 8)));
      expect(p.map((r) => r.at), [DateTime(2026, 12, 10, 18)]);
    });

    test('rien si la tâche est faite ou sans rappel', () {
      expect(plan(task(done: true)), isEmpty);
      expect(plan(task(reminders: const {})), isEmpty);
    });

    test('échéance aujourd\'hui tard : seul le jour J, si pas encore passé', () {
      final p = planReminders(
        task(due: DateTime(2026, 12, 10, 23, 59)),
        courseName: 'X',
        now: DateTime(2026, 12, 10, 7),
      );
      expect(p.map((r) => r.at), [DateTime(2026, 12, 10, 8)]);
    });

    test('identifiants des rappels = reminderId(tâche, rappel)', () {
      final p = plan(task());
      expect(p.map((r) => r.id).toSet(), {
        reminderId('t1', Reminder.dayBefore),
        reminderId('t1', Reminder.dayOf),
      });
    });
  });
}
