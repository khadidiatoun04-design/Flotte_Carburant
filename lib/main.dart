import 'package:material_ui/material_ui.dart';

// import 'database/database_helper.dart';
import 'database/station_dao.dart';

import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(body: Center(child: Text('Base créée'))),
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
