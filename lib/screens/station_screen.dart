import 'package:material_ui/material_ui.dart';

import '../database/station_dao.dart';
import '../models/station.dart';
import 'station_form_screen.dart';

class StationsScreen extends StatefulWidget {
  const StationsScreen({super.key});

  @override
  State<StationsScreen> createState() => _StationsScreenState();
}

class _StationsScreenState extends State<StationsScreen> {
  final _dao = StationDao();
  List<Station> _stations = [];
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final stations = await _dao.lister();
    if (!mounted) return;
    setState(() {
      _stations = stations;
      _chargement = false;
    });
  }

  Future<void> _ouvrirFormulaire([Station? station]) async {
    final modifie = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => StationFormScreen(station: station)),
    );
    if (modifie == true) await _charger();
  }

  Future<void> _changerEtat(Station station, bool actif) async {
    await _dao.changerEtat(station.id!, actif);
    await _charger();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Stations')),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : _stations.isEmpty
              ? const Center(child: Text('Aucune station'))
              : ListView.builder(
                  itemCount: _stations.length,
                  itemBuilder: (context, i) {
                    final station = _stations[i];
                    return ListTile(
                      leading: const Icon(Icons.local_gas_station),
                      title: Text(station.nom),
                      subtitle: Text('${station.ville} - ${station.adresse}'),
                      trailing: Switch(
                        value: station.actif,
                        onChanged: (v) => _changerEtat(station, v),
                      ),
                      onTap: () => _ouvrirFormulaire(station),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _ouvrirFormulaire(),
        child: const Icon(Icons.add),
      ),
    );
  }
}