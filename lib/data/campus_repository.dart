import 'package:campusflow_models/campusflow_models.dart';

/// Accès aux données de CampusFlow.
///
/// Interface volontairement petite : l'implémentation réelle est SQLite
/// (`SqliteCampusRepository`), les tests utilisent une version en mémoire.
abstract class CampusRepository {
  // ---------------------------------------------------------------- cours

  /// Tous les cours, triés par nom.
  Future<List<Course>> courses();

  /// Ajoute un cours et, si [userId] est donné, l'inscrit à cet utilisateur.
  Future<void> insertCourse(Course course, {String? userId});

  Future<void> updateCourse(Course course);

  /// Supprime le cours **et ses tâches** (ON DELETE CASCADE).
  Future<void> deleteCourse(String id);

  // ------------------------------------------------------------ utilisateur

  Future<User?> user();

  /// Met à jour le nom et l'e-mail (les cours inscrits ne changent pas).
  Future<void> updateUser(User user);

  // ---------------------------------------------------------------- tâches

  /// Toutes les tâches, triées par échéance croissante.
  Future<List<Task>> tasks();

  Future<void> insertTask(Task task);

  /// Remplace tous les champs de la tâche portant le même `id`.
  Future<void> updateTask(Task task);

  Future<void> setTaskDone(String id, bool isDone);

  Future<void> deleteTask(String id);

  // ------------------------------------------------------------ préférences

  /// Préférences locales (variante d'écran, grille, rappels par défaut…).
  Future<String?> setting(String key);

  Future<void> putSetting(String key, String value);
}
