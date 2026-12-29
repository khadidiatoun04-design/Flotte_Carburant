import 'dart:io';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../database/bon_carburant_dao.dart';
import '../database/conducteur_dao.dart';
import '../database/station_dao.dart';
import '../database/vehicule_dao.dart';
import '../models/bon_carburant.dart';
import '../models/conducteur.dart';
import '../models/station.dart';
import '../models/vehicule.dart';
import '../services/ticket_parser.dart';
import '../models/utilisateur.dart';
import '../services/auth_service.dart';

class BonFormScreen extends StatefulWidget {
  const BonFormScreen({
    super.key,
    required this.donnees,
    required this.cheminImage,
    this.bon,
  });

  final DonneesTicket donnees;
  final String cheminImage;
  final BonCarburant? bon;

  @override
  State<BonFormScreen> createState() => _BonFormScreenState();
}

class _BonFormScreenState extends State<BonFormScreen> {
  final _cle = GlobalKey<FormState>();
  final _dao = BonCarburantDao();
  final _formatDate = DateFormat('dd/MM/yyyy HH:mm');

  final _numero = TextEditingController();
  final _date = TextEditingController();
  final _carburant = TextEditingController();
  final _km = TextEditingController();
  final _litres = TextEditingController();
  final _prix = TextEditingController();
  final _montant = TextEditingController();

  List<Station> _stations = [];
  List<Vehicule> _vehicules = [];
  List<Conducteur> _conducteurs = [];
  int? _stationId, _vehiculeId, _conducteurId;
  bool _chargement = true;
  bool _enregistrement = false;

  @override
  void initState() {
    super.initState();
    final d = widget.donnees;
    _numero.text = d.numeroBon ?? '';
    _date.text = d.dateHeure == null ? '' : _formatDate.format(d.dateHeure!);
    _carburant.text = d.carburant ?? '';
    _km.text = d.kilometrage?.toString() ?? '';
    _litres.text = _texte(d.litres);
    _prix.text = _texte(d.prixUnitaire);
    _montant.text = _texte(d.montant);
    _charger();
  }

  @override
  void dispose() {
    for (final c in [
      _numero,
      _date,
      _carburant,
      _km,
      _litres,
      _prix,
      _montant,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String _texte(double? n) => n == null
      ? ''
      : (n == n.roundToDouble() ? n.round().toString() : n.toString());

  double? _nombre(String s) =>
      double.tryParse(s.replaceAll(' ', '').replaceAll(',', '.'));

  // "Station Oasis Thiès" et "STATION OASIS THIES" deviennent identiques
  String _simplifier(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[éèê]'), 'e')
      .replaceAll(RegExp('[^a-z0-9]'), '');

  Future<void> _charger() async {
    final stations = (await StationDao().lister())
        .where((s) => s.actif || s.id == widget.bon?.stationId)
        .toList();
    final vehicules = await VehiculeDao().lister();
    final profil = await AuthService().profilConnecte();
    final estConducteur = profil?.role == Role.conducteur;
    var conducteurs = await ConducteurDao().lister();
    if (estConducteur) {
      // Il ne voit que sa propre fiche
      conducteurs = conducteurs
          .where((c) => c.email.toLowerCase() == profil!.email.toLowerCase())
          .toList();
    }
    if (!mounted) return;

    final d = widget.donnees;
    setState(() {
      _stations = stations;
      _vehicules = vehicules;
      _conducteurs = conducteurs;

      // Présélection à partir du ticket
      for (final s in stations) {
        if (_simplifier(s.nom) == _simplifier(d.station ?? '')) {
          _stationId = s.id;
        }
      }
      for (final v in vehicules) {
        if (_simplifier(v.immatriculation) == _simplifier(d.plaque ?? '')) {
          _vehiculeId = v.id;
        }
      }
      for (final c in conducteurs) {
        if (_simplifier('${c.prenom} ${c.nom}') ==
            _simplifier(d.conducteur ?? '')) {
          _conducteurId = c.id;
        }
      }
      if (widget.bon != null) {
        _stationId = widget.bon!.stationId;
        _vehiculeId = widget.bon!.vehiculeId;
        _conducteurId = widget.bon!.conducteurId;
      }
      if (estConducteur && conducteurs.isNotEmpty) {
        _conducteurId = conducteurs.first.id;
      }
      _chargement = false;
    });
  }

  void _message(String texte) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));
  }

  Future<void> _enregistrer() async {
    if (!_cle.currentState!.validate()) return;
    if (_carburant.text.trim().isEmpty) {
      _message('Choisissez le carburant');
      return;
    }

    final DateTime date;
    try {
      date = _formatDate.parseStrict(_date.text.trim());
    } on FormatException {
      _message('Date invalide (jj/mm/aaaa hh:mm)');
      return;
    }

    final litres = _nombre(_litres.text)!;
    final prix = _nombre(_prix.text)!;
    final montant = _nombre(_montant.text)!;
    final km = _nombre(_km.text)!.round();
    final vehicule = _vehicules.firstWhere((v) => v.id == _vehiculeId);

    // Contrôles de cohérence
    if ((montant - litres * prix).abs() > 5) {
      _message(
        'Montant incohérent : litres × prix = '
        '${(litres * prix).round()} FCFA',
      );
      return;
    }
    if (litres > vehicule.capaciteReservoir) {
      _message(
        'Litres supérieurs au réservoir '
        '(${vehicule.capaciteReservoir} L)',
      );
      return;
    }
    if (km <= vehicule.kilometrage) {
      _message('Le kilométrage doit dépasser ${vehicule.kilometrage} km');
      return;
    }

    setState(() => _enregistrement = true);
    try {
      final nouveau = widget.bon == null;
      var destination = widget.cheminImage;
      if (nouveau) {
        final dossier = await getApplicationDocumentsDirectory();
        destination = p.join(
          dossier.path,
          'ticket_${DateTime.now().millisecondsSinceEpoch}'
          '${p.extension(widget.cheminImage)}',
        );
      }

      final bon = BonCarburant(
        id: widget.bon?.id,
        numeroBon: _numero.text.trim().toUpperCase(),
        dateHeure: date,
        vehiculeId: _vehiculeId,
        conducteurId: _conducteurId,
        stationId: _stationId,
        typeCarburant: _carburant.text.trim(),
        litres: litres,
        prixUnitaire: prix,
        montant: montant,
        kilometrage: km,
        statut: StatutBonCarburant.enAttenteValidation,
        cheminImage: destination,
        statutSync: BonCarburantDao.enAttente,
      );

      if (await _dao.existeDeja(bon)) {
        if (mounted) _message('Ce bon est déjà enregistré');
        return;
      }

      if (nouveau) {
        // Image et données enregistrées ensemble
        final image = await File(widget.cheminImage).copy(destination);
        try {
          await _dao.ajouter(bon);
        } catch (e) {
          await image.delete();
          rethrow;
        }
      } else {
        await _dao.modifier(bon);
      }

      if (!mounted) return;
      _message(
        nouveau ? 'Bon enregistré, en attente de validation' : 'Bon modifié',
      );
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Erreur enregistrement : $e');
      if (mounted) _message('Enregistrement impossible');
    } finally {
      if (mounted) setState(() => _enregistrement = false);
    }
  }

  Widget _champ(TextEditingController c, String label, {bool chiffre = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        keyboardType: chiffre ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        validator: (v) {
          if (v == null || v.trim().isEmpty) return 'Champ obligatoire';
          if (chiffre && (_nombre(v) ?? 0) <= 0) return 'Nombre invalide';
          return null;
        },
      ),
    );
  }

  Widget _liste(
    String label,
    int? valeur,
    Map<int, String> choix,
    ValueChanged<int?> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<int>(
        initialValue: valeur,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        items: [
          for (final e in choix.entries)
            DropdownMenuItem(value: e.key, child: Text(e.value)),
        ],
        onChanged: onChanged,
        validator: (v) => v == null ? 'Choisissez une valeur' : null,
      ),
    );
  }

  Widget _section(String titre, List<Widget> enfants) => Card(
    elevation: 0,
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(titre, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ...enfants,
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final carburant = _carburant.text.toUpperCase();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.bon == null ? 'Vérifier le bon' : 'Modifier le bon'),
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _cle,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _section('Photo du reçu', [
                      Image.file(
                        File(widget.cheminImage),
                        height: 180,
                        errorBuilder: (_, _, _) =>
                            const Text('Photo indisponible'),
                      ),
                    ]),
                    _section('Détails du bon', [
                      _champ(_numero, 'Numéro du bon'),
                      _champ(_date, 'Date (jj/mm/aaaa hh:mm)'),
                      _liste('Véhicule', _vehiculeId, {
                        for (final v in _vehicules)
                          v.id!: '${v.immatriculation} - ${v.marqueModele}',
                      }, (v) => _vehiculeId = v),
                      _liste('Conducteur', _conducteurId, {
                        for (final c in _conducteurs)
                          c.id!: '${c.prenom} ${c.nom}',
                      }, (v) => _conducteurId = v),
                      _liste('Station-service', _stationId, {
                        for (final s in _stations) s.id!: s.nom,
                      }, (v) => _stationId = v),
                      SegmentedButton<String>(
                        emptySelectionAllowed: true,
                        segments: const [
                          ButtonSegment(value: 'GASOIL', label: Text('Gasoil')),
                          ButtonSegment(
                            value: 'SUPER SANS PLOMB',
                            label: Text('Super'),
                          ),
                        ],
                        selected: {
                          if (carburant.contains('GASOIL')) 'GASOIL',
                          if (carburant.contains('SUPER')) 'SUPER SANS PLOMB',
                        },
                        onSelectionChanged: (s) => setState(
                          () => _carburant.text = s.isEmpty ? '' : s.first,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _champ(_km, 'Kilométrage (km)', chiffre: true),
                      Row(
                        children: [
                          Expanded(
                            child: _champ(_litres, 'Litres', chiffre: true),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _champ(_prix, 'Prix/L', chiffre: true),
                          ),
                        ],
                      ),
                      _champ(_montant, 'Montant TTC (FCFA)', chiffre: true),
                      AnimatedBuilder(
                        animation: Listenable.merge([_litres, _prix]),
                        builder: (context, _) => Text(
                          'Litres × prix = '
                          '${((_nombre(_litres.text) ?? 0) * (_nombre(_prix.text) ?? 0)).round()} FCFA',
                        ),
                      ),
                    ]),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFE86F24),
                        ),
                        onPressed: _enregistrement ? null : _enregistrer,
                        icon: const Icon(Icons.check),
                        label: const Text('Enregistrer le bon de carburant'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
