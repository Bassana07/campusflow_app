import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'state/deadlines_controller.dart';
import 'ui/home_shell.dart';
import 'ui/theme.dart';

class CampusFlowApp extends StatelessWidget {
  const CampusFlowApp({super.key, required this.controller});

  final DeadlinesController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CampusFlow',
      debugShowCheckedModeBanner: false,
      theme: buildWireframeTheme(),
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: HomeShell(controller: controller),
    );
  }
}
