import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../database/bon_carburant_dao.dart';
import '../database/conducteur_dao.dart';
import '../database/station_dao.dart';
import '../database/vehicule_dao.dart';
import '../models/bon_carburant.dart';
import '../models/utilisateur.dart';
import '../services/auth_service.dart';
import 'bon_detail_screen.dart';

import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import '../services/sync_service.dart';

class BonsScreen extends StatefulWidget {
  const BonsScreen({super.key});

  @override
  State<BonsScreen> createState() => _BonsScreenState();
}

class _BonsScreenState extends State<BonsScreen> {
  List<BonCarburant> _bons = [];
  Map<int, String> _stations = {}, _vehicules = {}, _conducteurs = {};
  bool _gestionnaire = false;
  bool _chargement = true;

  // Filtres (null = tous)
  int? _vehiculeId, _conducteurId, _stationId;
  StatutBonCarburant? _statut;
  DateTimeRange? _periode;

  StreamSubscription<List<ConnectivityResult>>? _reseau;

  @override
  void initState() {
    super.initState();
    _charger();
    _synchroniser();
    // Relance l'envoi quand la connexion revient
    _reseau = Connectivity().onConnectivityChanged.listen((resultats) {
      if (!resultats.contains(ConnectivityResult.none)) _synchroniser();
    });
  }

  @override
  void dispose() {
    _reseau?.cancel();
    super.dispose();
  }

  Future<void> _synchroniser({bool manuel = false}) async {
    final ok = await SyncService().synchroniser();
    if (!mounted) return;
    await _charger();
    if (manuel && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'Synchronisation terminée' : 'Échec, réessayez'),
        ),
      );
    }
  }

  Future<void> _charger() async {
    final profil = await AuthService().profilConnecte();
    final stations = await StationDao().lister();
    final vehicules = await VehiculeDao().lister();
    final conducteurs = await ConducteurDao().lister();
    final gestionnaire = profil?.role == Role.gestionnaire;

    // Un conducteur ne voit que ses bons
    int? monId;
    if (!gestionnaire) {
      for (final c in conducteurs) {
        if (c.email.toLowerCase() == profil?.email.toLowerCase()) {
          monId = c.id;
        }
      }
    }

    final bons = !gestionnaire && monId == null
        ? <BonCarburant>[]
        : await BonCarburantDao().lister(
            vehiculeId: _vehiculeId,
            conducteurId: gestionnaire ? _conducteurId : monId,
            stationId: _stationId,
            statut: _statut,
            dateDebut: _periode?.start,
            dateFin: _periode?.end,
          );

    if (!mounted) return;
    setState(() {
      _gestionnaire = gestionnaire;
      _bons = bons;
      _stations = {for (final s in stations) s.id!: s.nom};
      _vehicules = {for (final v in vehicules) v.id!: v.immatriculation};
      _conducteurs = {
        for (final c in conducteurs) c.id!: '${c.prenom} ${c.nom}',
      };
      _chargement = false;
    });
  }

  Widget _filtre<T>(
    String tous,
    T? valeur,
    Map<T, String> choix,
    ValueChanged<T?> onChanged,
  ) {
    return DropdownButton<T?>(
      isExpanded: true,
      value: valeur,
      items: [
        DropdownMenuItem<T?>(value: null, child: Text(tous)),
        for (final e in choix.entries)
          DropdownMenuItem<T?>(value: e.key, child: Text(e.value)),
      ],
      onChanged: (v) {
        onChanged(v);
        _charger();
      },
    );
  }

  Future<void> _choisirPeriode() async {
    final periode = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2025),
      lastDate: DateTime(2028),
    );
    if (periode == null) return;
    _periode = periode;
    _charger();
  }

  @override
  Widget build(BuildContext context) {
    final format = DateFormat('dd/MM/yyyy');

    return Scaffold(
      appBar: AppBar(
        title: Text(_gestionnaire ? 'Bons' : 'Mes bons'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: () => _synchroniser(manuel: true),
          ),
        ],
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                ExpansionTile(
                  title: const Text('Filtres'),
                  childrenPadding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _filtre<int>(
                      'Tous les véhicules',
                      _vehiculeId,
                      _vehicules,
                      (v) => _vehiculeId = v,
                    ),
                    if (_gestionnaire)
                      _filtre<int>(
                        'Tous les conducteurs',
                        _conducteurId,
                        _conducteurs,
                        (v) => _conducteurId = v,
                      ),
                    _filtre<int>(
                      'Toutes les stations',
                      _stationId,
                      _stations,
                      (v) => _stationId = v,
                    ),
                    _filtre<StatutBonCarburant>('Tous les statuts', _statut, {
                      for (final s in StatutBonCarburant.values)
                        s: libelleStatut(s),
                    }, (v) => _statut = v),
                    TextButton.icon(
                      onPressed: _choisirPeriode,
                      icon: const Icon(Icons.date_range),
                      label: Text(
                        _periode == null
                            ? 'Toutes les dates'
                            : '${format.format(_periode!.start)} - '
                                  '${format.format(_periode!.end)}',
                      ),
                    ),
                    if (_periode != null)
                      TextButton(
                        onPressed: () {
                          _periode = null;
                          _charger();
                        },
                        child: const Text('Effacer les dates'),
                      ),
                  ],
                ),
                Expanded(
                  child: _bons.isEmpty
                      ? const Center(child: Text('Aucun bon'))
                      : ListView.builder(
                          itemCount: _bons.length,
                          itemBuilder: (context, i) {
                            final bon = _bons[i];
                            final couleur = couleurStatut(bon.statut);
                            return Card(
                              elevation: 0,
                              color: Colors.white,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: couleur.withValues(
                                    alpha: 0.15,
                                  ),
                                  child: Icon(
                                    Icons.local_gas_station,
                                    color: couleur,
                                  ),
                                ),
                                title: Text(bon.numeroBon),
                                subtitle: Text(
                                  '${format.format(bon.dateHeure)} · '
                                  '${_vehicules[bon.vehiculeId] ?? '?'}\n'
                                  '${bon.montant.round()} FCFA',
                                ),
                                isThreeLine: true,
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      libelleStatut(bon.statut),
                                      style: TextStyle(
                                        color: couleur,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Icon(
                                      bon.statutSync == 'synchronise'
                                          ? Icons.cloud_done
                                          : Icons.cloud_upload,
                                      size: 18,
                                    ),
                                  ],
                                ),
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => BonDetailScreen(
                                        bon: bon,
                                        gestionnaire: _gestionnaire,
                                        vehicule:
                                            _vehicules[bon.vehiculeId] ?? '?',
                                        conducteur:
                                            _conducteurs[bon.conducteurId] ??
                                            '?',
                                        station:
                                            _stations[bon.stationId] ?? '?',
                                      ),
                                    ),
                                  );
                                  _synchroniser();
                                },
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
