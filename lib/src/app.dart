import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'ui/home_screen.dart';
import 'ui/widgets.dart';

class FatooraApp extends StatelessWidget {
  const FatooraApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          title: state.s.appName,
          debugShowCheckedModeBanner: false,
          locale: Locale(state.arabic ? 'ar' : 'en'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: ThemeData(
            useMaterial3: true,
            fontFamily: 'Tajawal',
            colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00695C)),
            cardTheme: CardThemeData(
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              color: const Color(0xFFF1F5F4),
            ),
            inputDecorationTheme: InputDecorationTheme(
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
          ),
          home: state.loaded
              ? const HomeScreen()
              : const Scaffold(body: Center(child: CircularProgressIndicator())),
        ),
      ),
    );
  }
}
