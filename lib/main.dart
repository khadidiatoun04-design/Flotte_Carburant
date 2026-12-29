import 'package:flotte_carburant/screens/demarrage_screen.dart';
import 'package:material_ui/material_ui.dart';

// import 'database/database_helper.dart';
import 'database/station_dao.dart';

import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'screens/connexion_screen.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF0B4F5C),
        primary: const Color(0xFF0B4F5C),
        secondary: const Color(0xFFE86F24),
        primaryContainer: const Color(0xFFD7EAEE),
      ),
      scaffoldBackgroundColor: const Color(0xFFF4F7F8),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        tileColor: Colors.white,
        iconColor: const Color(0xFF0B4F5C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFFD9E2E5)),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Color(0xFFE86F24),
        foregroundColor: Colors.white,
      ),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: base.copyWith(
        appBarTheme: base.appBarTheme.copyWith(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF0D252C),
        ),
      ),
      home: const DemarrageScreen(),
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // await DatabaseHelper.db;
  final dao = StationDao();
  await dao.chargerStationInitiales();
  debugPrint('Stations : ${(await dao.lister()).length}');
  runApp(const MyApp());
}
