/// Utilitaires de dates en français (sans dépendance à `intl`).
///
/// Toutes les dates manipulées sont en heure locale. On évite
/// `DateTime.add(Duration(days: n))` qui se décale d'une heure lors des
/// changements d'heure : on passe par le constructeur `DateTime(y, m, d + n)`.
library;

const _weekdays = [
  'lundi',
  'mardi',
  'mercredi',
  'jeudi',
  'vendredi',
  'samedi',
  'dimanche',
];
const _weekdaysShort = ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'];
const _weekdayInitials = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
const _months = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];
const _monthsShort = [
  'janv.',
  'févr.',
  'mars',
  'avr.',
  'mai',
  'juin',
  'juil.',
  'août',
  'sept.',
  'oct.',
  'nov.',
  'déc.',
];

/// Minuit (début de journée) de [d].
DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// [d] décalée de [n] jours (négatif autorisé), à minuit.
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Lundi (minuit) de la semaine contenant [d].
DateTime startOfWeek(DateTime d) => addDays(d, 1 - d.weekday);

/// Heure limite par défaut d'une tâche : 23 h 59 le jour choisi.
DateTime endOfDay(DateTime d) => DateTime(d.year, d.month, d.day, 23, 59);

String weekdayName(DateTime d) => _weekdays[d.weekday - 1];

String weekdayInitial(DateTime d) => _weekdayInitials[d.weekday - 1];

String _capitalize(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

/// « Jeudi 10 décembre ».
String longDate(DateTime d) =>
    '${_capitalize(weekdayName(d))} ${d.day} ${_months[d.month - 1]}';

/// « 10 déc. ».
String shortDate(DateTime d) => '${d.day} ${_monthsShort[d.month - 1]}';

/// « jeu. 10 déc. » (pour les puces et les sous-titres compacts).
String compactDay(DateTime d) =>
    '${_weekdaysShort[d.weekday - 1]} ${shortDate(d)}';

/// « Aujourd'hui », « Demain », « Hier » ou la date longue.
String dayLabel(DateTime day, DateTime today) {
  if (sameDay(day, today)) return "Aujourd'hui";
  if (sameDay(day, addDays(today, 1))) return 'Demain';
  if (sameDay(day, addDays(today, -1))) return 'Hier';
  return longDate(day);
}

/// Titre + légende d'un en-tête de jour : la légende (date complète) n'est
/// ajoutée que lorsque le titre est « Aujourd'hui », « Demain » ou « Hier ».
(String, String?) dayHeading(DateTime day, DateTime today) {
  final label = dayLabel(day, today);
  final isRelative = sameDay(day, today) ||
      sameDay(day, addDays(today, 1)) ||
      sameDay(day, addDays(today, -1));
  return (label, isRelative ? longDate(day) : null);
}

/// « 9h05 », « 23h59 ».
String timeLabel(DateTime d) =>
    '${d.hour}h${d.minute.toString().padLeft(2, '0')}';

/// « 7 – 13 décembre » ou « 28 nov. – 4 déc. ».
String weekRangeLabel(DateTime monday) {
  final sunday = addDays(monday, 6);
  if (monday.month == sunday.month) {
    return '${monday.day} – ${sunday.day} ${_months[sunday.month - 1]}';
  }
  return '${shortDate(monday)} – ${shortDate(sunday)}';
}

/// Premier jour (minuit) du mois de [d].
DateTime firstOfMonth(DateTime d) => DateTime(d.year, d.month);

/// Mois précédent / suivant (toujours le 1er du mois).
DateTime addMonths(DateTime d, int n) => DateTime(d.year, d.month + n);

/// « Décembre 2026 ».
String monthTitle(DateTime d) => '${_capitalize(_months[d.month - 1])} ${d.year}';

/// Les 42 jours (6 semaines, lundi → dimanche) affichés pour le mois de [d].
List<DateTime> monthGridDays(DateTime d) {
  final start = startOfWeek(firstOfMonth(d));
  return List.generate(42, (i) => addDays(start, i), growable: false);
}
