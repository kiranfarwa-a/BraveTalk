import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/home.dart';
import 'screens/learn.dart';
import 'screens/library.dart';
import 'screens/progress.dart';
import 'screens/settings.dart';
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
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        body: SafeArea(
          child: switch (_tab) {
            0 => HomeScreen(store: store, goTo: (i) => setState(() => _tab = i)),
            1 => LibraryScreen(store: store),
            2 => ProgressScreen(store: store),
            3 => const LearnScreen(),
            _ => SettingsScreen(store: store),
          },
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.forum_outlined), label: 'Practise'),
            NavigationDestination(icon: Icon(Icons.insights_outlined), label: 'Progress'),
            NavigationDestination(icon: Icon(Icons.menu_book_outlined), label: 'Learn'),
            NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
          ],
        ),
      ),
    );
  }
}
