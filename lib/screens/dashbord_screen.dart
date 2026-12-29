import 'package:material_ui/material_ui.dart';

import '../database/bon_carburant_dao.dart';
import '../database/conducteur_dao.dart';
import '../database/vehicule_dao.dart';
import '../models/bon_carburant.dart';
import '../models/conducteur.dart';
import '../models/vehicule.dart';
import 'bon_detail_screen.dart';

import 'package:fl_chart/fl_chart.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Vehicule> _vehicules = [];
  List<Conducteur> _conducteurs = [];
  List<BonCarburant> _bons = [];
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final vehicules = await VehiculeDao().lister();
    final conducteurs = await ConducteurDao().lister();
    final bons = await BonCarburantDao().lister();
    if (!mounted) return;
    setState(() {
      _vehicules = vehicules;
      _conducteurs = conducteurs;
      _bons = bons;
      _chargement = false;
    });
  }

  // Les bons rejetés ne sont pas comptés
  Iterable<BonCarburant> get _comptes =>
      _bons.where((b) => b.statut != StatutBonCarburant.rejete);

  // Dépenses par mois : {"2026-12": 196652}
  Map<String, double> get _depenses {
    final total = <String, double>{};
    for (final b in _comptes) {
      final mois =
          '${b.dateHeure.year}-'
          '${b.dateHeure.month.toString().padLeft(2, '0')}';
      total[mois] = (total[mois] ?? 0) + b.montant;
    }
    return total;
  }

  // Litres aux 100 km, ou null s'il n'y a pas assez de pleins
  double? _consommation(int vehiculeId) {
    final pleins = _comptes.where((b) => b.vehiculeId == vehiculeId).toList()
      ..sort((a, b) => a.kilometrage.compareTo(b.kilometrage));
    if (pleins.length < 2) return null;

    final distance = pleins.last.kilometrage - pleins.first.kilometrage;
    if (distance <= 0) return null;

    final litres = pleins.skip(1).fold<double>(0, (s, b) => s + b.litres);
    return litres / distance * 100;
  }

  Widget _titre(String texte) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Text(texte, style: Theme.of(context).textTheme.titleMedium),
  );

  Widget _carte(String label, String valeur) => Card(
    child: ListTile(
      title: Text(label),
      trailing: Text(valeur, style: Theme.of(context).textTheme.titleLarge),
    ),
  );
  Widget _graphique(List<String> mois, Map<String, double> depenses) {
    const aucun = AxisTitles(sideTitles: SideTitles(showTitles: false));

    return SizedBox(
      height: 220,
      child: BarChart(
        BarChartData(
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
          titlesData: FlTitlesData(
            topTitles: aucun,
            rightTitles: aucun,
            leftTitles: aucun,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (valeur, meta) {
                  final m = mois[valeur.toInt()];
                  return Text('${m.substring(5)}/${m.substring(2, 4)}');
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < mois.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: depenses[mois[i]]!,
                    width: 28,
                    color: const Color(0xFF0B4F5C),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final actifs = _vehicules.where((v) => v.etat == EtatVehicule.actif).length;
    final litres = _comptes.fold<double>(0, (s, b) => s + b.litres);
    final depenses = _depenses;
    final mois = depenses.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(title: const Text('Tableau de bord')),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _carte('Véhicules', '${_vehicules.length}'),
                _carte('Véhicules actifs', '$actifs'),
                _carte('Conducteurs', '${_conducteurs.length}'),
                _carte('Litres consommés', '${litres.toStringAsFixed(2)} L'),
                _titre('Ravitaillements par statut'),
                for (final s in StatutBonCarburant.values)
                  _carte(
                    libelleStatut(s),
                    '${_bons.where((b) => b.statut == s).length}',
                  ),
                _titre('Dépenses mensuelles'),
                if (mois.isNotEmpty) _graphique(mois, depenses),
                if (mois.isEmpty) const Text('Aucune dépense'),
                for (final m in mois)
                  _carte(
                    '${m.substring(5)}/${m.substring(0, 4)}',
                    '${depenses[m]!.round()} FCFA',
                  ),
                _titre('Consommation moyenne'),
                for (final v in _vehicules)
                  _carte(
                    v.immatriculation,
                    _consommation(v.id!) == null
                        ? '—'
                        : '${_consommation(v.id!)!.toStringAsFixed(1)} L/100',
                  ),
              ],
            ),
    );
  }
}
