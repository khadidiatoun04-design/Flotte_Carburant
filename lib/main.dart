import 'package:material_ui/material_ui.dart';
// import 'database/database_helper.dart';
import 'database/station_dao.dart';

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
  // await DatabaseHelper.db;
  final dao = StationDao();
  await dao.chargerStationInitiales();
  debugPrint('Stations : ${(await dao.lister()).length}');
  runApp(const MyApp());
}
