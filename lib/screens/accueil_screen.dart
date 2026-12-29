import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../database/bon_carburant_dao.dart';
import '../database/conducteur_dao.dart';
import '../database/vehicule_dao.dart';
import '../models/bon_carburant.dart';
import '../models/utilisateur.dart';
import '../services/auth_service.dart';
import '../services/sync_service.dart';
import 'bons_sreen.dart';
import 'conducteur_screen.dart';
import 'connexion_screen.dart';
import 'dashbord_screen.dart';
import 'scan_screen.dart';
import 'station_screen.dart';
import 'vehicule_screen.dart';

const _petrole = Color(0xFF0B4F5C);
const _orange = Color(0xFFE86F24);

class AccueilScreen extends StatefulWidget {
  final Utilisateur utilisateur;

  const AccueilScreen({super.key, required this.utilisateur});

  @override
  State<AccueilScreen> createState() => _AccueilScreenState();
}

class _AccueilScreenState extends State<AccueilScreen> {
  List<BonCarburant> _bons = [];
  Map<int, String> _plaques = {};

  bool get _gestionnaire => widget.utilisateur.role == Role.gestionnaire;

  @override
  void initState() {
    super.initState();
    _charger();
    _synchroniser();
  }

  Future<void> _charger() async {
    var bons = await BonCarburantDao().lister();
    final vehicules = await VehiculeDao().lister();

    if (!_gestionnaire) {
      final email = widget.utilisateur.email.toLowerCase();
      final mesIds = (await ConducteurDao().lister())
          .where((c) => c.email.toLowerCase() == email)
          .map((c) => c.id)
          .toSet();
      bons = bons.where((b) => mesIds.contains(b.conducteurId)).toList();
    }

    if (!mounted) return;
    setState(() {
      _bons = bons;
      _plaques = {for (final v in vehicules) v.id!: v.immatriculation};
    });
  }

  Future<void> _synchroniser() async {
    await SyncService().synchroniser();
    if (mounted) await _charger();
  }

  Future<void> _ouvrir(Widget ecran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => ecran));
    if (mounted) await _charger();
  }

  Future<void> _deconnecter() async {
    await AuthService().deconnecter();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const ConnexionScreen()),
      (route) => false,
    );
  }

  String _fcfa(double n) =>
      '${NumberFormat('#,###').format(n.round()).replaceAll(',', ' ')} FCFA';

  Widget _bandeau() {
    final maintenant = DateTime.now();
    final depenses = _bons
        .where(
          (b) =>
              b.statut != StatutBonCarburant.rejete &&
              b.dateHeure.year == maintenant.year &&
              b.dateHeure.month == maintenant.month,
        )
        .fold<double>(0, (s, b) => s + b.montant);
    final aValider = _bons
        .where((b) => b.statut == StatutBonCarburant.enAttenteValidation)
        .length;
    final aEnvoyer = _bons
        .where((b) => b.statutSync != BonCarburantDao.synchronise)
        .length;

    const blanc = TextStyle(color: Colors.white);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _petrole,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bonjour, ${widget.utilisateur.prenom}',
            style: blanc.copyWith(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          Text(_gestionnaire ? 'Gestionnaire' : 'Conducteur', style: blanc),
          const SizedBox(height: 16),
          const Text('Dépenses du mois', style: blanc),
          Text(
            _fcfa(depenses),
            style: blanc.copyWith(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          Text('$aValider bon(s) en attente de validation', style: blanc),
          const Divider(color: Colors.white24, height: 24),
          Row(
            children: [
              Expanded(
                child: Text('$aEnvoyer bon(s) à synchroniser', style: blanc),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _orange),
                onPressed: _synchroniser,
                icon: const Icon(Icons.sync),
                label: const Text('Synchroniser'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _carte(
    String titre,
    String detail,
    IconData icone,
    Widget ecran, {
    bool accent = false,
  }) {
    final texte = accent ? Colors.white : const Color(0xFF0D252C);

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: accent ? _orange : Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: accent ? _orange : const Color(0xFFD9E2E5)),
      ),
      child: InkWell(
        onTap: () => _ouvrir(ecran),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: accent
                    ? Colors.white24
                    : const Color(0xFFD7EAEE),
                child: Icon(icone, color: accent ? Colors.white : _petrole),
              ),
              const Spacer(),
              Text(
                titre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: texte, fontWeight: FontWeight.bold),
              ),
              Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: texte, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recents = _bons
        .where((b) => b.statut == StatutBonCarburant.enAttenteValidation)
        .take(3)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Flotte Carburant'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Déconnexion',
            onPressed: _deconnecter,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _bandeau(),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.2,
            children: [
              _carte(
                'Scanner un ticket',
                'Nouveau bon',
                Icons.photo_camera,
                const ScanScreen(),
                accent: true,
              ),
              _carte(
                _gestionnaire ? 'Bons' : 'Mes bons',
                '${_bons.length} bon(s)',
                Icons.receipt_long,
                const BonsScreen(),
              ),
              if (_gestionnaire) ...[
                _carte(
                  'Véhicules',
                  '${_plaques.length} suivi(s)',
                  Icons.local_shipping,
                  const VehiculesScreen(),
                ),
                _carte(
                  'Conducteurs',
                  'Fiches',
                  Icons.people,
                  const ConducteursScreen(),
                ),
                _carte(
                  'Stations',
                  'Liste',
                  Icons.location_on,
                  const StationsScreen(),
                ),
                _carte(
                  'Tableau de bord',
                  'Indicateurs',
                  Icons.bar_chart,
                  const DashboardScreen(),
                ),
              ],
            ],
          ),
          if (recents.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              _gestionnaire ? 'Bons à valider' : 'Bons en attente',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final b in recents)
              Card(
                elevation: 0,
                color: Colors.white,
                child: ListTile(
                  title: Text(b.numeroBon),
                  subtitle: Text(
                    '${_plaques[b.vehiculeId] ?? '?'} · '
                    '${DateFormat('dd/MM/yyyy').format(b.dateHeure)}',
                  ),
                  trailing: Text(_fcfa(b.montant)),
                  onTap: () => _ouvrir(const BonsScreen()),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
