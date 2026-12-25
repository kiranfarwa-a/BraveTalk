import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/home.dart';
import 'screens/info.dart';
import 'store.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(BraveTalkApp(store: Store(await SharedPreferences.getInstance())));
}

class BraveTalkApp extends StatelessWidget {
  const BraveTalkApp({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'BraveTalk',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: const Color(0xFF5B3DF5),
          useMaterial3: true,
          inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
        ),
        home: Shell(store: store),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key, required this.store});
  final Store store;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) => Scaffold(
          body: SafeArea(
            child: switch (_tab) {
              0 => HomeScreen(store: widget.store),
              1 => ProgressScreen(store: widget.store),
              2 => const TipsScreen(),
              _ => SettingsScreen(store: widget.store),
            },
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.school_outlined), label: 'My vivas'),
              NavigationDestination(icon: Icon(Icons.insights_outlined), label: 'Progress'),
              NavigationDestination(icon: Icon(Icons.lightbulb_outline), label: 'Tips'),
              NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
            ],
          ),
        ),
      );
}
