import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:masarefi/ui/appearance.dart';
import 'package:masarefi/ui/home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Masarefi());
}

class Masarefi extends StatelessWidget {
  const Masarefi({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<(ThemeMode, Color)>(
      valueListenable: appearance,
      builder: (context, style, child) => MaterialApp(
        title: 'مصاريفي',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        themeMode: style.$1,
        theme: ThemeData(colorSchemeSeed: style.$2, useMaterial3: true),
        darkTheme: ThemeData(
          colorSchemeSeed: style.$2,
          brightness: Brightness.dark,
          useMaterial3: true,
        ),
        home: const Home(),
      ),
    );
  }
}
