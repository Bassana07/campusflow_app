# CampusFlow

Suivi des échéances académiques, **100 % local** : toutes les données vivent
dans une base SQLite sur le téléphone (aucun réseau, aucun compte).

## Lancer l'app sur un téléphone Android

Le dossier ne contient pas les dossiers de plateforme (`android/`…). Dans
l'ordre, à la racine du projet (là où se trouve `pubspec.yaml`) :

```bash
flutter create . --platforms=android --project-name campusflow --org bf.campus
flutter pub get
dart run tool/setup_android.dart      # rappels : manifeste + gradle (relançable sans risque)
dart run flutter_launcher_icons       # icône de l'app (logo CampusFlow)
flutter devices                       # le téléphone doit apparaître
flutter run
```

`flutter create .` ne touche ni à `lib/` ni à `test/`.
`tool/setup_android.dart` ajoute dans `android/` ce qu'exige le plugin de
notifications (permissions, « receivers », *core library desugaring*) et
renomme l'appli en « CampusFlow ». S'il ne trouve pas un bloc attendu, il le
dit et indique la ligne à ajouter à la main.

Tests : `flutter test` (`test/sqlite_repository_test.dart` a besoin de la
bibliothèque système `libsqlite3` sur votre poste).

## Navigation

Barre du bas à 4 onglets, logo dans la barre du haut :

| Onglet | Contenu | Bouton flottant |
|---|---|---|
| **Échéances** | Ce qui est dû cette semaine, 3 variantes A/B/C, recherche (loupe) | Ajouter |
| **Agenda** | Calendrier du mois + tâches du jour choisi | Ajouter (au jour choisi) |
| **Cours** | Liste des cours → fiche d'un cours | Nouveau cours |
| **Moi** | Profil, statistiques, rappels par défaut, grille, à propos | — |

## Fonctionnalités

- **Gestion des cours** : créer, modifier, supprimer (avec confirmation : les
  tâches du cours sont supprimées aussi). La fiche d'un cours liste toutes ses
  tâches.
- **Modifier une tâche** : toucher la ligne ouvre la fiche (titre, jour, heure,
  cours, priorité, rappels, notes, suppression). La case à gauche coche ; glisser
  vers la gauche supprime (« Annuler » dans la snackbar).
- **Priorité et notes** : basse / normale / haute (drapeau bleu sur la ligne) et
  notes libres.
- **Rappels** (notifications locales) : « la veille à 18h » et/ou « le jour même
  à 8h », réglables par tâche, avec des valeurs par défaut modifiables dans
  *Moi*. Un rappel déjà passé, ou qui tomberait après l'échéance, n'est pas
  programmé. Cocher une tâche annule ses rappels ; la décocher les reprogramme.
  À chaque démarrage, tous les rappels sont recalculés depuis la base.
- **Recherche et filtres** : sur *toutes* les tâches (pas seulement la semaine),
  dans le titre, les notes et le nom du cours, sans tenir compte des accents ni
  des majuscules ; filtres *Toutes / À faire / Faites / En retard* et par cours.

L'ajout rapide reste à **2 appuis** (bouton « Ajouter » → titre → « Ajouter »),
« Plus d'options » donne l'heure, la priorité, les rappels et les notes.

## Rappels : ce qu'il faut savoir

- Android 13+ demande l'autorisation d'afficher des notifications : elle est
  demandée la première fois qu'une tâche avec rappel est enregistrée (ou via
  *Moi → Autoriser*). *Moi → Notification d'essai* vérifie que tout marche.
- Les rappels sont programmés en mode **inexact** (pas de permission « alarmes
  exactes ») : Android peut les décaler de quelques minutes.
- Certains constructeurs (Xiaomi, Huawei, Oppo, Tecno, Infinix…) tuent les applis
  en arrière-plan : si un rappel n'arrive pas, désactivez l'optimisation de
  batterie pour CampusFlow dans les réglages du téléphone.

## Respect du brief (écran Échéances)

- **360×800 dp**, **Material 3**, grille de 8 dp visible (réglable dans *Moi*),
  **un seul accent** `#1F5FBF`, aucune ombre, pas de rouge.
- **Cibles 48 dp** : lignes ≥ 56 dp, boutons / icônes / champs ≥ 48 dp, cases du
  calendrier 52 dp, cases de la bande B ≈ 51 dp.
- **Contraste AA** (calculé) : texte `#1A1A1A` 17,4:1 · secondaire `#595959` 7,0:1
  · accent `#1F5FBF` 6,1:1 (texte blanc dessus 6,1:1) · bordures `#767676` 4,5:1.
  L'état n'est jamais porté par la couleur seule.
- **Une main** : actions principales en bas.

## Base SQLite (version 2)

Fichier `campusflow.db`, clés étrangères activées.

```
users(id PK, name, email)
courses(id PK, name, teacher, credits >= 0)
user_courses(user_id → users, course_id → courses)        PK composite
tasks(id PK, title, course_id → courses ON DELETE CASCADE,
      due_date TEXT ISO-8601 local, is_done 0/1,
      priority 0/1/2, notes TEXT, reminders INTEGER)       -- v2
settings(setting_key PK, setting_value)
```

`reminders` est un masque de bits : 1 = veille 18h, 2 = jour J 8h.

**Migration** : v1 → v2 dans `onUpgrade` (`ALTER TABLE … ADD COLUMN … DEFAULT`).
Une installation existante garde toutes ses tâches (priorité normale, sans notes
ni rappels). Pour une future v3, ajouter un palier `if (oldVersion < 3)` dans
`AppDatabase._upgrade` et incrémenter `AppDatabase.version`.

Au **premier lancement** uniquement, la base est remplie depuis `FakeRepository`
(cours et utilisateur) et de quelques tâches de démo ; `kSeedDemoTasks = false`
(`lib/data/app_database.dart`) pour livrer sans tâches de démo.

## Architecture

```
packages/campusflow_models/   vos modèles : Task (+ priorité, notes, rappels), Course, User
lib/
  core/                       dates en français, recherche sans accents
  data/                       SQLite : schéma + migrations, dépôt (interface + impl), mappers
  reminders/                  planificateur pur, service abstrait, impl flutter_local_notifications
  state/deadlines_controller  état central (ChangeNotifier) : tâches, cours, profil, rappels
  ui/                         thème wireframe, shell à 4 onglets, écrans, formulaires, variantes A/B/C
tool/setup_android.dart       configuration Android des rappels
test/                         planificateur, contrôleur, SQLite réel (+ migration), parcours UI
```

Les modèles ne connaissent pas SQLite : `data/mappers.dart` convertit lignes ↔
modèles via vos `fromJson` (donc leur validation). Les écritures sont appliquées
à l'écran tout de suite puis enregistrées ; en cas d'échec les données sont relues
et un message s'affiche. Une erreur de notification n'empêche jamais
l'enregistrement d'une tâche.

## Suite logique (priorités 2 et 3)

Emploi du temps hebdomadaire, examens, sous-tâches, tâches récurrentes, widget
d'accueil, notes et moyennes, minuteur de révision, sauvegarde/restauration de la
base, thème sombre, bouton flottant à gauche pour les gauchers.
