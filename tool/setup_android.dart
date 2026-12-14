// Prépare le dossier android/ généré par `flutter create` pour les rappels.
//
// Usage (à la racine du projet, après `flutter create`) :
//
//     dart run tool/setup_android.dart
//
// Ce que fait le script (sans danger si on le relance : il ne duplique rien) :
//  - AndroidManifest.xml : permissions de notification et « receivers » du
//    plugin flutter_local_notifications, nom d'appli « CampusFlow » ;
//  - android/app/build.gradle(.kts) : « core library desugaring », exigé par
//    le plugin.
import 'dart:io';

const _desugarVersion = '2.1.4';

const _permissions = [
  'android.permission.POST_NOTIFICATIONS',
  'android.permission.RECEIVE_BOOT_COMPLETED',
];

const _receivers = '''
        <receiver
            android:exported="false"
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver
            android:exported="false"
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED" />
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON" />
            </intent-filter>
        </receiver>
''';

void main() {
  final androidDir = Directory('android');
  if (!androidDir.existsSync()) {
    stderr.writeln(
      "Dossier android/ introuvable. Lancez d'abord :\n"
      '  flutter create . --platforms=android --project-name campusflow --org bf.campus',
    );
    exit(1);
  }

  final changes = <String>[];
  var failed = false;

  failed |= !_patchManifest(changes);
  failed |= !_patchGradle(changes);

  if (changes.isEmpty && !failed) {
    stdout.writeln('Rien à faire : Android est déjà configuré.');
  } else {
    for (final c in changes) {
      stdout.writeln('✔ $c');
    }
  }
  if (failed) exit(1);
}

bool _patchManifest(List<String> changes) {
  final file = File('android/app/src/main/AndroidManifest.xml');
  if (!file.existsSync()) {
    stderr.writeln('✘ ${file.path} introuvable.');
    return false;
  }
  var text = file.readAsStringSync();
  final original = text;

  for (final permission in _permissions) {
    if (!text.contains(permission)) {
      text = text.replaceFirst(
        '<application',
        '<uses-permission android:name="$permission"/>\n    <application',
      );
      changes.add('Manifest : permission $permission');
    }
  }

  if (!text.contains('ScheduledNotificationReceiver')) {
    if (text.contains('</application>')) {
      text = text.replaceFirst('</application>', '$_receivers    </application>');
      changes.add('Manifest : receivers des notifications programmées');
    } else {
      stderr.writeln('✘ Balise </application> introuvable dans le manifeste.');
      return false;
    }
  }

  if (text.contains('android:label="campusflow"')) {
    text = text.replaceFirst(
      'android:label="campusflow"',
      'android:label="CampusFlow"',
    );
    changes.add('Manifest : nom de l’appli « CampusFlow »');
  }

  if (text != original) file.writeAsStringSync(text);
  return true;
}

bool _patchGradle(List<String> changes) {
  final kts = File('android/app/build.gradle.kts');
  final groovy = File('android/app/build.gradle');
  final isKts = kts.existsSync();
  final file = isKts ? kts : groovy;
  if (!file.existsSync()) {
    stderr.writeln('✘ android/app/build.gradle(.kts) introuvable.');
    return false;
  }

  var text = file.readAsStringSync();
  final original = text;
  var ok = true;

  final enableLine = isKts
      ? 'isCoreLibraryDesugaringEnabled = true'
      : 'coreLibraryDesugaringEnabled true';
  if (!text.contains('oreLibraryDesugaringEnabled')) {
    if (text.contains('compileOptions {')) {
      text = text.replaceFirst(
        'compileOptions {',
        'compileOptions {\n        $enableLine',
      );
      changes.add('Gradle : desugaring activé');
    } else {
      stderr.writeln(
        '✘ Bloc compileOptions introuvable dans ${file.path}.\n'
        '  Ajoutez-y à la main : $enableLine',
      );
      ok = false;
    }
  }

  if (!text.contains('desugar_jdk_libs')) {
    final dep = isKts
        ? 'coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:$_desugarVersion")'
        : "coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:$_desugarVersion'";
    text = '${text.trimRight()}\n\ndependencies {\n    $dep\n}\n';
    changes.add('Gradle : dépendance desugar_jdk_libs:$_desugarVersion');
  }

  if (text != original) file.writeAsStringSync(text);
  return ok;
}
