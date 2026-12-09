import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app_state.dart';
import 'notifications.dart';
import 'shopping.dart';
import 'ui/start_screen.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');
  final notifier = Notifier(describeSum: describeSum);
  await notifier.init();
  final state = AppState(notifier);
  final shopping = ShoppingState();
  await Future.wait([state.load(), shopping.load()]);
  runApp(RememberApp(state: state, shopping: shopping));
}

class RememberApp extends StatelessWidget {
  const RememberApp({super.key, required this.state, required this.shopping});
  final AppState state;
  final ShoppingState shopping;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ShoppingScope(
        state: shopping,
        child: MaterialApp(
          title: 'Remember',
          debugShowCheckedModeBanner: false,
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          home: const StartScreen(),
        ),
      ),
    );
  }
}
