import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../database/vehicule_dao.dart';
import '../models/vehicule.dart';
import 'vehicule_form_screen.dart';
import 'vehicule_detail_screen.dart';

class VehiculesScreen extends StatefulWidget {
  const VehiculesScreen({super.key});

  @override
  State<VehiculesScreen> createState() => _VehiculesScreenState();
}

class _VehiculesScreenState extends State<VehiculesScreen> {
  final _dao = VehiculeDao();
  List<Vehicule> _vehicules = [];
  String _recherche = '';

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final liste = await _dao.lister(recherche: _recherche);
    if (!mounted) return;
    setState(() => _vehicules = liste);
  }

  Future<void> _ouvrirFormulaire([Vehicule? vehicule]) async {
    final modifie = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => VehiculeFormScreen(vehicule: vehicule)),
    );
    if (modifie == true) await _charger();
  }

  Future<void> _supprimer(Vehicule vehicule) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Supprimer ${vehicule.immatriculation} ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirme != true) return;

    try {
      await _dao.supprimer(vehicule);
      await _charger();
    } on DatabaseException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Suppression impossible : véhicule déjà utilisé'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Véhicules')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Rechercher une immatriculation',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (texte) {
                _recherche = texte.trim();
                _charger();
              },
            ),
          ),
          Expanded(
            child: _vehicules.isEmpty
                ? const Center(child: Text('Aucun véhicule'))
                : ListView.builder(
                    itemCount: _vehicules.length,
                    itemBuilder: (context, i) {
                      final v = _vehicules[i];
                      return ListTile(
                        leading: const Icon(Icons.local_shipping),
                        title: Text(v.immatriculation),
                        subtitle: Text('${v.marqueModele} - ${v.etat.name}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => _supprimer(v),
                        ),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => VehiculeDetailScreen(vehicule: v),
                            ),
                          );
                          await _charger();
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _ouvrirFormulaire(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
