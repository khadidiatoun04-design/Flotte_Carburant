import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../database/affectation_dao.dart';
import '../database/bon_carburant_dao.dart';
import '../database/conducteur_dao.dart';
import '../database/vehicule_dao.dart';
import '../models/bon_carburant.dart';
import '../models/conducteur.dart';
import '../models/vehicule.dart';
import 'vehicule_form_screen.dart';

class VehiculeDetailScreen extends StatefulWidget {
  final Vehicule vehicule;

  const VehiculeDetailScreen({super.key, required this.vehicule});

  @override
  State<VehiculeDetailScreen> createState() => _VehiculeDetailScreenState();
}

class _VehiculeDetailScreenState extends State<VehiculeDetailScreen> {
  late Vehicule _vehicule = widget.vehicule;
  List<Conducteur> _conducteurs = [];
  List<Map<String, dynamic>> _affectations = [];
  List<BonCarburant> _pleins = [];
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final id = widget.vehicule.id!;
    final vehicules = await VehiculeDao().lister();
    final conducteurs = await ConducteurDao().lister();
    final affectations = await AffectationDao().historique(id);
    final pleins = await BonCarburantDao().lister(vehiculeId: id);
    if (!mounted) return;
    setState(() {
      _vehicule = vehicules.firstWhere((v) => v.id == id);
      _conducteurs = conducteurs;
      _affectations = affectations;
      _pleins = pleins;
      _chargement = false;
    });
  }

  String _date(String iso) =>
      DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(iso));

  void _afficher(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _modifier() async {
    final modifie = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
          builder: (_) => VehiculeFormScreen(vehicule: _vehicule)),
    );
    if (modifie == true) await _charger();
  }

  Future<void> _affecter() async {
    if (_conducteurs.isEmpty) {
      _afficher('Ajoutez d\'abord un conducteur');
      return;
    }
    final choisi = await showDialog<Conducteur>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Choisir un conducteur'),
        children: [
          for (final c in _conducteurs)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, c),
              child: Text('${c.prenom} ${c.nom}'),
            ),
        ],
      ),
    );
    if (choisi == null || choisi.id == _vehicule.conducteurId) return;

    try {
      await AffectationDao().affecter(_vehicule.id!, choisi.id!);
      await _charger();
    } on DatabaseException catch (e) {
      debugPrint('Erreur affectation : $e');
      if (mounted) _afficher('Affectation impossible');
    }
  }

  Widget _titre(String texte) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
        child: Text(texte, style: Theme.of(context).textTheme.titleMedium),
      );

  Widget _info(String libelle, String valeur) =>
      ListTile(dense: true, title: Text(libelle), trailing: Text(valeur));

  @override
  Widget build(BuildContext context) {
    final conducteur = _conducteurs
        .where((c) => c.id == _vehicule.conducteurId)
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(_vehicule.immatriculation),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: _chargement ? null : _modifier,
          ),
        ],
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                _info('Modèle', _vehicule.marqueModele),
                _info('Type', _vehicule.type),
                _info('Carburant', _vehicule.carburant),
                _info('Réservoir', '${_vehicule.capaciteReservoir} L'),
                _info('Kilométrage', '${_vehicule.kilometrage} km'),
                _info('État', _vehicule.etat.name),
                _info(
                  'Conducteur',
                  conducteur == null
                      ? 'Aucun'
                      : '${conducteur.prenom} ${conducteur.nom}',
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FilledButton(
                    onPressed: _affecter,
                    child: const Text('Affecter un conducteur'),
                  ),
                ),
                _titre('Historique des affectations'),
                if (_affectations.isEmpty)
                  const ListTile(title: Text('Aucune affectation')),
                for (final a in _affectations)
                  ListTile(
                    leading: const Icon(Icons.history),
                    title: Text('${a['prenom']} ${a['nom']}'),
                    subtitle: Text(
                      'Du ${_date(a['date_debut'] as String)}'
                      '${a['date_fin'] == null ? ' - en cours' : ' au ${_date(a['date_fin'] as String)}'}',
                    ),
                  ),
                _titre('Historique des pleins'),
                if (_pleins.isEmpty)
                  const ListTile(title: Text('Aucun plein')),
                for (final p in _pleins)
                  ListTile(
                    leading: const Icon(Icons.local_gas_station),
                    title: Text('${p.litres} L - ${p.montant} FCFA'),
                    subtitle: Text(_date(p.dateHeure.toIso8601String())),
                  ),
              ],
            ),
    );
  }
}