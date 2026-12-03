import 'package:courier/screens/auth.dart';
import 'package:courier/state/delivery_state.dart';
import 'package:courier/state/session_state.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/api.dart';
import 'services/clock.dart';
import 'services/controller.dart';
import 'services/outbox.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final clock = ClockOffset(prefs);
  final api = CourierApi(onServerTime: clock.noteServerTime);
  final controller =
  CourierController(api: api, outbox: Outbox(prefs), clock: clock)..start();

  runApp(
    // State lives above MaterialApp so every screen and bottom sheet can reach
    // it with context.watch / context.read, and nothing is passed through
    // constructors.
    MultiProvider(
      providers: [
        ChangeNotifierProvider<CourierController>.value(value: controller),
        ChangeNotifierProvider<SessionState>(create: (_) => SessionState(prefs)),
        ChangeNotifierProvider<DeliveryListState>(
            create: (_) => DeliveryListState()),
      ],
      child: const CourierApp(),
    ),
  );
}

class CourierApp extends StatelessWidget {
  const CourierApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF111111),
      brightness: Brightness.light,
    );
    return MaterialApp(
      title: 'Kerbwise Courier',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          titleTextStyle: TextStyle(
              fontSize: 22, fontWeight: FontWeight.w800, color: Colors.black),
        ),
        // Big targets for gloves and cracked screens. Text sizes are left to
        // the phone's own large-text setting.
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(60),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(60),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
      ),
      home: const AuthGate(),
    );
  }
}