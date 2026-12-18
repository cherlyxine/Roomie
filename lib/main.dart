import 'package:flutter/foundation.dart' show kDebugMode;
import 'screens/noise_sensor_poc.dart';
import 'widgets/ui.dart';
import 'screens/welcome.dart';
import 'screens/home.dart';
import 'screens/tasks.dart';
import 'screens/calendar.dart';
import 'screens/together.dart';
import 'screens/profile.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kDebugMode && const bool.fromEnvironment('NOISE_POC')) {
    runApp(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: NoiseSensorPoc(),
      ),
    );
    return;
  }
  await db.init();
  runApp(const Roomie());
}

class Roomie extends StatelessWidget {
  const Roomie({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Roomie',
    scaffoldMessengerKey: messenger,
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'DM',
      scaffoldBackgroundColor: Colors.white,
      colorScheme: ColorScheme.fromSeed(
        seedColor: ink,
        primary: ink,
        surface: Colors.white,
      ),
      appBarTheme: const AppBarTheme(backgroundColor: Colors.white),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: mist,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: sun,
        height: 72,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontSize: 11, color: ink),
        ),
      ),
    ),
    home: ListenableBuilder(
      listenable: db,
      builder: (_, _) => db.ready
          ? Shell(key: ValueKey(db.id))
          : const Scaffold(body: SafeArea(child: Welcome())),
    ),
  );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  void go(int i) => setState(() => tab = i);
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (db.tour) {
        tour(context, go);
      } else if (db.alerts) {
        final n = db
            .all('task')
            .where((t) => owner(t) == db.uid && !done(t))
            .length;
        if (n > 0) tell('$n chores left for you this week.');
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: [Home(go), Tasks(), Calendar(), Together(), Profile()][tab],
        ),
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab,
      onDestinationSelected: go,
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.check), label: 'Tasks'),
        NavigationDestination(
          icon: Icon(Icons.calendar_today_outlined),
          label: 'Calendar',
        ),
        NavigationDestination(
          icon: Icon(Icons.people_alt_outlined),
          label: 'Together',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          label: 'Profile',
        ),
      ],
    ),
  );
}
