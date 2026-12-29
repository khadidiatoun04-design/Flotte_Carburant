import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../database/bon_carburant_dao.dart';
import '../database/conducteur_dao.dart';
import '../database/station_dao.dart';
import '../database/vehicule_dao.dart';
import '../models/bon_carburant.dart';
import '../models/station.dart';
import '../models/vehicule.dart';

const _petrole = Color(0xFF0B4F5C);
const _orange = Color(0xFFE86F24);
const _gris = Color(0xFF4E666E);

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Vehicule> _vehicules = [];
  List<Station> _stations = [];
  List<BonCarburant> _bons = [];
  int _nbConducteurs = 0;
  int _periode = 6; // en mois, 0 = tout
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final vehicules = await VehiculeDao().lister();
    final conducteurs = await ConducteurDao().lister();
    final stations = await StationDao().lister();
    final bons = await BonCarburantDao().lister();
    if (!mounted) return;
    setState(() {
      _vehicules = vehicules;
      _nbConducteurs = conducteurs.length;
      _stations = stations;
      _bons = bons;
      _chargement = false;
    });
  }

  String _fcfa(double n) =>
      '${NumberFormat('#,###').format(n.round()).replaceAll(',', ' ')} FCFA';

  String _litres(double n) => '${n.toStringAsFixed(1).replaceAll('.', ',')} L';

  String _cle(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';

  double _somme(Iterable<BonCarburant> bons) =>
      bons.fold(0, (s, b) => s + b.montant);

  double _volume(Iterable<BonCarburant> bons) =>
      bons.fold(0, (s, b) => s + b.litres);

  List<BonCarburant> get _duPeriode {
    if (_periode == 0) return _bons;
    final maintenant = DateTime.now();
    final debut = DateTime(maintenant.year, maintenant.month - _periode + 1);
    return _bons.where((b) => !b.dateHeure.isBefore(debut)).toList();
  }

  // Les mois affichés, y compris ceux sans dépense
  List<DateTime> _mois(List<BonCarburant> bons) {
    final maintenant = DateTime.now();
    var nombre = _periode;
    if (nombre == 0) {
      nombre = 1;
      for (final b in bons) {
        final ecart =
            (maintenant.year - b.dateHeure.year) * 12 +
            maintenant.month -
            b.dateHeure.month +
            1;
        if (ecart > nombre) nombre = ecart;
      }
    }
    return [
      for (var i = nombre - 1; i >= 0; i--)
        DateTime(maintenant.year, maintenant.month - i),
    ];
  }

  // Litres aux 100 km : il faut au moins deux pleins
  double? _consommation(int vehiculeId) {
    final pleins =
        _bons
            .where(
              (b) =>
                  b.vehiculeId == vehiculeId &&
                  b.statut != StatutBonCarburant.rejete,
            )
            .toList()
          ..sort((a, b) => a.kilometrage.compareTo(b.kilometrage));
    if (pleins.length < 2) return null;
    final distance = pleins.last.kilometrage - pleins.first.kilometrage;
    if (distance <= 0) return null;
    return _volume(pleins.skip(1)) / distance * 100;
  }

  Widget _bloc(Widget enfant) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFD9E2E5)),
    ),
    child: enfant,
  );

  Widget _section(String titre, List<Widget> contenu) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: _bloc(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titre,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ...contenu,
        ],
      ),
    ),
  );

  Widget _kpi(
    String label,
    String valeur,
    String detail, {
    Color couleur = const Color(0xFF0D252C),
  }) => _bloc(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: _gris)),
        FittedBox(
          child: Text(
            valeur,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: couleur,
            ),
          ),
        ),
        Text(
          detail,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: _gris),
        ),
      ],
    ),
  );

  Widget _graphique(List<DateTime> mois, List<double> montants) {
    final pic = montants.reduce((a, b) => a > b ? a : b);
    if (pic == 0) return const Text('Aucune dépense sur la période');
    const aucun = AxisTitles(sideTitles: SideTitles(showTitles: false));
    const petit = TextStyle(fontSize: 10, color: _gris);

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          maxY: pic * 1.2,
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(drawVerticalLine: false),
          titlesData: FlTitlesData(
            topTitles: aucun,
            rightTitles: aucun,
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (v, meta) =>
                    Text('${(v / 1000).round()} k', style: petit),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, meta) => Text(
                  DateFormat('MM/yy').format(mois[v.toInt()]),
                  style: petit,
                ),
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < montants.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: montants[i],
                    width: montants.length > 6 ? 10 : 24,
                    color: montants[i] == pic ? _orange : _petrole,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _barre(String label, double montant, double total) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: 8),
            Text(
              _fcfa(montant),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: total == 0 ? 0 : montant / total,
          minHeight: 7,
          borderRadius: BorderRadius.circular(4),
          color: _petrole,
          backgroundColor: const Color(0xFFEBF0F2),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (_chargement) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Les bons rejetés ne comptent pas dans les montants
    final periode = _duPeriode;
    final comptes = periode
        .where((b) => b.statut != StatutBonCarburant.rejete)
        .toList();
    int nombre(StatutBonCarburant s) =>
        periode.where((b) => b.statut == s).length;

    final total = _somme(comptes);
    final volume = _volume(comptes);
    final actifs = _vehicules.where((v) => v.etat == EtatVehicule.actif).length;

    final mois = _mois(comptes);
    final montants = [
      for (final m in mois)
        _somme(comptes.where((b) => _cle(b.dateHeure) == _cle(m))),
    ];

    final gasoil = _somme(
      comptes.where((b) => b.typeCarburant.toUpperCase().contains('GASOIL')),
    );
    final superc = total - gasoil;
    final partGasoil = total == 0 ? 0 : (gasoil / total * 100).round();

    final parStation = [
      for (final s in _stations)
        (s.nom, _somme(comptes.where((b) => b.stationId == s.id))),
    ].where((e) => e.$2 > 0).toList()..sort((a, b) => b.$2.compareTo(a.$2));

    final parVehicule = [
      for (final v in _vehicules)
        (v, comptes.where((b) => b.vehiculeId == v.id).toList()),
    ]..sort((a, b) => _somme(b.$2).compareTo(_somme(a.$2)));

    return Scaffold(
      appBar: AppBar(title: const Text('Tableau de bord')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Dépenses en FCFA, hors bons rejetés',
            style: TextStyle(color: _gris),
          ),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 3, label: Text('3 mois')),
              ButtonSegment(value: 6, label: Text('6 mois')),
              ButtonSegment(value: 0, label: Text('Tout')),
            ],
            selected: {_periode},
            onSelectionChanged: (s) => setState(() => _periode = s.first),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.45,
            children: [
              _kpi(
                'Dépenses totales',
                _fcfa(total),
                '${comptes.length} bon(s) comptés',
              ),
              _kpi(
                'Volume consommé',
                _litres(volume),
                'Gasoil $partGasoil % du budget',
              ),
              _kpi(
                'Bons validés',
                '${nombre(StatutBonCarburant.valide)}',
                '${nombre(StatutBonCarburant.enAttenteValidation)} en attente · '
                    '${nombre(StatutBonCarburant.rejete)} rejeté(s)',
                couleur: Colors.green,
              ),
              _kpi(
                'Moyenne par bon',
                _fcfa(comptes.isEmpty ? 0 : total / comptes.length),
                'FCFA par plein',
              ),
              _kpi('Véhicules', '${_vehicules.length}', '$actifs actif(s)'),
              _kpi('Conducteurs', '$_nbConducteurs', 'enregistrés'),
            ],
          ),
          _section('Dépenses mensuelles', [_graphique(mois, montants)]),
          _section('Répartition par carburant', [
            _barre('Gasoil', gasoil, total),
            _barre('Super', superc, total),
          ]),
          _section('Stations les plus utilisées', [
            if (parStation.isEmpty) const Text('Aucune donnée'),
            for (final e in parStation.take(4)) _barre(e.$1, e.$2, total),
          ]),
          _section('Véhicules : dépenses et consommation', [
            if (parVehicule.isEmpty) const Text('Aucun véhicule'),
            for (var i = 0; i < parVehicule.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: const Color(0xFFD7EAEE),
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            parVehicule[i].$1.immatriculation,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            _consommation(parVehicule[i].$1.id!) == null
                                ? '— L/100 km'
                                : '${_consommation(parVehicule[i].$1.id!)!.toStringAsFixed(1)} L/100 km',
                            style: const TextStyle(fontSize: 12, color: _gris),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          _fcfa(_somme(parVehicule[i].$2)),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          _litres(_volume(parVehicule[i].$2)),
                          style: const TextStyle(fontSize: 12, color: _gris),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ]),
        ],
      ),
    );
  }
}
